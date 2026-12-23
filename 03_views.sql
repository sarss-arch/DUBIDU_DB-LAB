-- ============================================================================
--  DUBIDU — VIEW
--  8 view untuk dashboard, pencocokan, dan pelaporan.
--  Kegunaannya ditulis di komentar setiap view.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Fungsi bantu: city_of(domisili): mengambil nama kota dari domisili.
-- "Lowokwaru, Malang" → "malang"; "Malang, Jawa Timur" → "malang".
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION city_of(domicile text) RETURNS text
LANGUAGE sql IMMUTABLE AS $$
  WITH parts AS (
    SELECT TRIM(p) AS part, ord
    FROM UNNEST(STRING_TO_ARRAY(COALESCE(domicile, ''), ',')) WITH ORDINALITY AS t(p, ord)
    WHERE TRIM(p) <> ''
  )
  SELECT LOWER(COALESCE(
    (SELECT part FROM parts
      WHERE LOWER(part) !~ '^(jawa|dki|di |daerah istimewa|banten|bali$|sumatera|sumatra|riau|jambi|bengkulu|lampung|bangka|kalimantan|sulawesi|gorontalo|maluku|papua|nusa tenggara|ntb|ntt|aceh|indonesia)'
      ORDER BY ord DESC LIMIT 1),
    (SELECT part FROM parts ORDER BY ord LIMIT 1)))
$$;

-- ----------------------------------------------------------------------------
-- V1. vw_admin_dashboard_stats
-- kartu ringkasan web admin.
-- Hanya menghitung akun sungguhan (isDemo = false).
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_admin_dashboard_stats AS
SELECT
  (SELECT COUNT(*) FROM "User" WHERE role = 'PARENT'       AND "isDemo" = false) AS total_parents,
  (SELECT COUNT(*) FROM "User" WHERE role = 'TEACHER'      AND "isDemo" = false) AS total_teachers,
  (SELECT COUNT(*) FROM "User" WHERE role = 'PSYCHOLOGIST' AND "isDemo" = false) AS total_psychologists,
  (SELECT COUNT(*) FROM "Child" c JOIN "User" p ON p.id = c."parentId" WHERE p."isDemo" = false) AS total_children,
  (SELECT COUNT(*) FROM "TeacherProfile" tp JOIN "User" u ON u.id = tp."userId"
     WHERE tp."verificationStatus" = 'PENDING' AND u."isDemo" = false) AS pending_teacher_verifications,
  (SELECT COUNT(*) FROM "Engagement" e JOIN "User" p ON p.id = e."parentId"
     WHERE e.status = 'ACTIVE' AND p."isDemo" = false) AS active_engagements,
  (SELECT COUNT(*) FROM "Consultation" c JOIN "User" p ON p.id = c."parentId" WHERE p."isDemo" = false) AS total_consultations,
  (SELECT COUNT(*) FROM "Payment" WHERE status = 'VERIFYING') AS payments_waiting_verification;

-- ----------------------------------------------------------------------------
-- V2. vw_teacher_verification_queue
-- antrian verifikasi shadow teacher.
-- Menampilkan jumlah dokumen dan rata-rata level keahlian (self vs dipakai matching).
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_teacher_verification_queue AS
SELECT
  u.id                               AS teacher_user_id,
  u."fullName"                       AS teacher_name,
  tp.title,
  tp.area,
  tp."experienceYears"               AS experience_years,
  tp."verificationStatus"            AS verification_status,
  (SELECT COUNT(*) FROM "TeacherDocument" d WHERE d."teacherId" = tp.id)                         AS total_documents,
  (SELECT COUNT(*) FROM "TeacherDocument" d WHERE d."teacherId" = tp.id AND d.status = 'PENDING') AS pending_documents,
  (SELECT ROUND(AVG(s."selfLevel"), 1) FROM "TeacherSkill" s WHERE s."teacherId" = tp.id)       AS avg_self_level,
  (SELECT ROUND(AVG(s.level), 1)       FROM "TeacherSkill" s WHERE s."teacherId" = tp.id)       AS avg_matching_level,
  tp."updatedAt"                     AS last_updated
FROM "TeacherProfile" tp
JOIN "User" u ON u.id = tp."userId"
WHERE u."isDemo" = false;

-- ----------------------------------------------------------------------------
-- V3. vw_smart_matching_score
-- Skor kecocokan anak dan shadow teacher.
-- Skor dasar 0–99 = 75% keahlian + 15% rating + 10% lokasi:
--   keahlian : rata-rata TeacherSkill.level pada bidang yang dibutuhkan anak (ChildNeed → NeedOption.skill);
--              bidang yang tidak dikuasai teacher dihitung 0; anak tanpa kebutuhan = 50
--   rating   : rating/5 × 100, teacher tanpa ulasan = 70
--   lokasi   : kota sama = 100, jarak ≤ 30 km = 75, selain itu 45 (jarak dihitung haversine)
-- Hanya teacher VERIFIED. (Di aplikasi, kata kunci pada Child.diagnosis juga menambah bidang
-- dan skor ini lalu digabung dengan skor AI 40:60 — bagian AI tidak disimpan di view.)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_smart_matching_score AS
WITH child_skill AS (
  SELECT DISTINCT cn."childId", no.skill
  FROM "ChildNeed" cn JOIN "NeedOption" no ON no.id = cn."needOptionId"
  WHERE no.skill IS NOT NULL
),
pair AS (
  SELECT c.id AS child_id, c.name AS child_name, p.id AS parent_id,
         p.domicile AS parent_domicile, p.latitude AS p_lat, p.longitude AS p_lon,
         tp.id AS teacher_profile_id, t.id AS teacher_user_id, t."fullName" AS teacher_name,
         t.domicile AS teacher_domicile, t.latitude AS t_lat, t.longitude AS t_lon,
         tp.rating, tp."reviewCount"
  FROM "Child" c
  JOIN "User" p ON p.id = c."parentId"
  CROSS JOIN "TeacherProfile" tp
  JOIN "User" t ON t.id = tp."userId"
  WHERE tp."verificationStatus" = 'VERIFIED' AND t."isActive" AND t."isDemo" = p."isDemo"
),
need AS (
  SELECT pr.child_id, pr.teacher_profile_id,
         COALESCE(AVG(COALESCE(ts.level, 0)), 50) AS need_score
  FROM pair pr
  LEFT JOIN child_skill cs ON cs."childId" = pr.child_id
  LEFT JOIN "TeacherSkill" ts ON ts."teacherId" = pr.teacher_profile_id AND ts.skill = cs.skill
  GROUP BY pr.child_id, pr.teacher_profile_id
),
scored AS (
  SELECT pr.*,
         n.need_score,
         CASE WHEN pr."reviewCount" > 0 THEN pr.rating / 5 * 100 ELSE 70 END AS rating_score,
         CASE WHEN pr.p_lat IS NULL OR pr.t_lat IS NULL THEN NULL
              ELSE ROUND((2 * 6371 * ASIN(SQRT(
                     POWER(SIN(RADIANS(pr.t_lat - pr.p_lat) / 2), 2) +
                     COS(RADIANS(pr.p_lat)) * COS(RADIANS(pr.t_lat)) *
                     POWER(SIN(RADIANS(pr.t_lon - pr.p_lon) / 2), 2))))::numeric, 1)
         END AS distance_km
  FROM pair pr
  JOIN need n ON n.child_id = pr.child_id AND n.teacher_profile_id = pr.teacher_profile_id
)
SELECT
  child_id, child_name, teacher_user_id, teacher_name,
  ROUND(need_score::numeric, 1)   AS skill_score,
  ROUND(rating_score::numeric, 1) AS rating_score,
  distance_km,
  location_score,
  LEAST(99, ROUND(need_score * 0.75 + rating_score * 0.15 + location_score * 0.10))::int AS match_score,
  RANK() OVER (PARTITION BY child_id
               ORDER BY LEAST(99, ROUND(need_score * 0.75 + rating_score * 0.15 + location_score * 0.10)) DESC) AS rank_for_child
FROM (
  SELECT s.*,
         CASE
           WHEN city_of(s.parent_domicile) = city_of(s.teacher_domicile) THEN 100
           WHEN s.distance_km IS NOT NULL AND s.distance_km <= 30 THEN 75
           ELSE 45
         END AS location_score
  FROM scored s
) x;

-- ----------------------------------------------------------------------------
-- V4. vw_engagement_progress
-- kartu "Teacher saat ini":
-- sesi selesai / total, sesi berikutnya, dan total yang sudah dibayar orang tua.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_engagement_progress AS
SELECT
  e.id                         AS engagement_id,
  c.name                       AS child_name,
  p."fullName"                 AS parent_name,
  t."fullName"                 AS teacher_name,
  e.status,
  e.phase,
  e."ratePerSession"           AS rate_per_session,
  e."totalSessions"            AS total_sessions,
  COUNT(s.id) FILTER (WHERE s.status = 'DONE')      AS sessions_done,
  COUNT(s.id) FILTER (WHERE s.status = 'SCHEDULED') AS sessions_scheduled,
  ROUND(100.0 * COUNT(s.id) FILTER (WHERE s.status = 'DONE') / e."totalSessions", 1) AS progress_percent,
  MIN(s."startAt") FILTER (WHERE s.status = 'SCHEDULED' AND s."startAt" >= now()) AS next_session_at,
  (SELECT COALESCE(SUM(pay.amount), 0) FROM "Payment" pay
     WHERE pay.purpose = 'ENGAGEMENT' AND pay."referenceId" = e.id AND pay.status = 'PAID') AS total_paid
FROM "Engagement" e
JOIN "Child" c ON c.id = e."childId"
JOIN "User" p  ON p.id = e."parentId"
JOIN "User" t  ON t.id = e."teacherUserId"
LEFT JOIN "Session" s ON s."engagementId" = e.id
GROUP BY e.id, c.name, p."fullName", t."fullName";

-- ----------------------------------------------------------------------------
-- V5. vw_teacher_monthly_earnings
-- Pendapatan teacher = SUM(Payment.payeeAmount) berstatus PAID.
-- Komisi platform = amount − payeeAmount (10%, atau 5% bila teacher berlangganan Dubidu Plus).
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_teacher_monthly_earnings AS
SELECT
  u.id                                          AS teacher_user_id,
  u."fullName"                                  AS teacher_name,
  TO_CHAR(pay."paidAt" + INTERVAL '7 hours', 'YYYY-MM') AS month_wib,
  COUNT(*)                                      AS paid_transactions,
  SUM(pay.amount)                               AS gross_amount,
  SUM(pay."payeeAmount")                        AS teacher_income,
  SUM(pay.amount - pay."payeeAmount")           AS platform_commission
FROM "Payment" pay
JOIN "User" u ON u.id = pay."payeeUserId"
WHERE pay.purpose = 'ENGAGEMENT' AND pay.status = 'PAID'
GROUP BY u.id, u."fullName", TO_CHAR(pay."paidAt" + INTERVAL '7 hours', 'YYYY-MM');

-- ----------------------------------------------------------------------------
-- V6. vw_payment_verification_queue
-- admin mencocokkan bukti transfer
-- dengan mutasi rekening berdasarkan amountDue (nominal + kode unik).
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_payment_verification_queue AS
SELECT
  pay.id                      AS payment_id,
  pay."invoiceNo"             AS invoice_no,
  u."fullName"                AS payer_name,
  pay.purpose,
  pay.amount,
  pay."uniqueCode"            AS unique_code,
  pay."amountDue"             AS amount_due,
  pm.label                    AS transfer_to,
  pay."proofSenderName"       AS proof_sender_name,
  pay."proofUrl"              AS proof_url,
  pay."proofSubmittedAt"      AS proof_submitted_at,
  pay."expiresAt"             AS expires_at
FROM "Payment" pay
JOIN "User" u ON u.id = pay."userId"
LEFT JOIN "PaymentMethod" pm ON pm.id = pay."manualMethodId"
WHERE pay.status = 'VERIFYING';

-- ----------------------------------------------------------------------------
-- V7. vw_child_progress_monthly
-- Tren nilai laporan anak per bulan.
-- Rata-rata nilai (1–5) per aspek per anak per bulan dari report card shadow teacher.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_child_progress_monthly AS
SELECT
  c.id                                               AS child_id,
  c.name                                             AS child_name,
  TO_CHAR(s."startAt" + INTERVAL '7 hours', 'YYYY-MM') AS month_wib,
  rs.aspect,
  COUNT(DISTINCT r.id)                               AS total_reports,
  ROUND(AVG(rs.value)::numeric, 2)                   AS avg_score,
  BOOL_OR(r."needsAttention")                        AS any_needs_attention
FROM "SessionReport" r
JOIN "Session" s      ON s.id = r."sessionId"
JOIN "Child" c        ON c.id = r."childId"
JOIN "ReportScore" rs ON rs."reportId" = r.id
GROUP BY c.id, c.name, TO_CHAR(s."startAt" + INTERVAL '7 hours', 'YYYY-MM'), rs.aspect;

-- ----------------------------------------------------------------------------
-- V8. vw_psychologist_available_slots
-- Daftar slot psikolog beserta harga setelah diskon.
-- Slot kosong di masa depan beserta harga setelah diskon psikolog.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_psychologist_available_slots AS
SELECT
  ps.id                                   AS psychologist_id,
  u."fullName"                            AS psychologist_name,
  ps.title,
  sl.id                                   AS slot_id,
  sl."startAt" + INTERVAL '7 hours'       AS start_at_wib,
  ps."durationMinutes"                    AS duration_min,
  ps."basePrice"                          AS base_price,
  ps."discountPercent"                    AS discount_percent,
  ps."basePrice" - ROUND(ps."basePrice" * ps."discountPercent" / 100.0)::int AS price_after_discount
FROM "PsychologistSlot" sl
JOIN "PsychologistProfile" ps ON ps.id = sl."psychologistId"
JOIN "User" u ON u.id = ps."userId"
WHERE sl."isBooked" = false AND sl."startAt" > now() AND u."isActive";
