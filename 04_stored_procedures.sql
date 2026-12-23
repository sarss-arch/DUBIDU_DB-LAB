-- ============================================================================
--  DUBIDU — STORED PROCEDURE (PostgreSQL 15+)
--  8 stored procedure untuk transaksi utama.
--  Parameter INOUT dipakai untuk mengembalikan id/nilai hasil ke pemanggil (CALL).
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Fungsi bantu: id unik untuk primary key, dan nomor invoice "DUB-xxxx".
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION new_id() RETURNS text
LANGUAGE sql VOLATILE AS $$ SELECT 'c' || SUBSTR(REPLACE(gen_random_uuid()::text, '-', ''), 1, 24) $$;

CREATE OR REPLACE FUNCTION new_invoice_no() RETURNS text
LANGUAGE sql VOLATILE AS $$
  SELECT 'DUB-' || UPPER(TO_HEX((EXTRACT(EPOCH FROM clock_timestamp()) * 1000)::bigint)) || (100 + FLOOR(RANDOM() * 900))::int
$$;

-- ----------------------------------------------------------------------------
-- SP1. sp_verify_teacher
-- Verifikasi shadow teacher oleh admin.
-- Admin memverifikasi / menolak shadow teacher. Teacher wajib sudah mengisi level keahlian.
-- Status dokumen PENDING ikut diperbarui, lalu teacher diberi notifikasi.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_verify_teacher(
  p_teacher_user_id text,
  p_status          "VerificationStatus",   -- 'VERIFIED' | 'REJECTED'
  p_note            text DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
  v_profile_id text;
BEGIN
  IF p_status NOT IN ('VERIFIED', 'REJECTED') THEN
    RAISE EXCEPTION 'Status verifikasi harus VERIFIED atau REJECTED';
  END IF;

  SELECT id INTO v_profile_id FROM "TeacherProfile" WHERE "userId" = p_teacher_user_id;
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Profil teacher tidak ditemukan';
  END IF;

  IF p_status = 'VERIFIED' AND NOT EXISTS (SELECT 1 FROM "TeacherSkill" WHERE "teacherId" = v_profile_id) THEN
    RAISE EXCEPTION 'Teacher belum mengisi level keahlian. Minta teacher melengkapi profil dulu.';
  END IF;

  UPDATE "TeacherProfile"
     SET "verificationStatus" = p_status,
         "verifiedAt" = CASE WHEN p_status = 'VERIFIED' THEN now() ELSE NULL END,
         "updatedAt" = now()
   WHERE id = v_profile_id;

  UPDATE "TeacherDocument"
     SET status = p_status, note = p_note
   WHERE "teacherId" = v_profile_id AND status = 'PENDING';

  INSERT INTO "Notification" (id, "userId", category, icon, tone, title, body, tag)
  VALUES (new_id(), p_teacher_user_id, 'LAINNYA',
          CASE WHEN p_status = 'VERIFIED' THEN 'check-decagram' ELSE 'alert-circle' END,
          CASE WHEN p_status = 'VERIFIED' THEN 'green' ELSE 'red' END,
          CASE WHEN p_status = 'VERIFIED' THEN 'Profilmu sudah terverifikasi ✅' ELSE 'Verifikasi profil ditolak' END,
          CASE WHEN p_status = 'VERIFIED'
               THEN 'Selamat! Kamu sekarang bisa melihat dan mengajukan diri ke anak yang cocok.'
               ELSE 'Dokumen perlu diperbaiki. ' || COALESCE(p_note, 'Silakan upload ulang dokumen pendukung.') END,
          'Verifikasi');
END;
$$;

-- ----------------------------------------------------------------------------
-- SP2. sp_create_engagement
-- tombol "Deal".
-- Kontrak hanya boleh dibuat dari pengajuan berstatus ACCEPTED dan hanya sekali.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_create_engagement(
  p_application_id   text,
  p_rate_per_session int,
  p_total_sessions   int,
  p_frequency        text,
  p_location         text,
  p_start_date       date,
  INOUT p_engagement_id text DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
  v_app       "Application"%ROWTYPE;
  v_parent_id text;
  v_child     text;
BEGIN
  SELECT * INTO v_app FROM "Application" WHERE id = p_application_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Pengajuan tidak ditemukan'; END IF;
  IF v_app.status <> 'ACCEPTED' THEN
    RAISE EXCEPTION 'Pengajuan harus diterima dulu sebelum membuat kontrak';
  END IF;
  IF EXISTS (SELECT 1 FROM "Engagement" WHERE "applicationId" = p_application_id) THEN
    RAISE EXCEPTION 'Kontrak untuk pengajuan ini sudah ada';
  END IF;
  IF p_rate_per_session <= 0 OR p_total_sessions <= 0 THEN
    RAISE EXCEPTION 'Tarif dan jumlah sesi harus lebih dari 0';
  END IF;

  SELECT "parentId", name INTO v_parent_id, v_child FROM "Child" WHERE id = v_app."childId";

  p_engagement_id := new_id();
  INSERT INTO "Engagement" (id, "applicationId", "childId", "teacherUserId", "parentId", status,
                            "ratePerSession", "totalSessions", frequency, location, "startDate")
  VALUES (p_engagement_id, p_application_id, v_app."childId", v_app."teacherUserId", v_parent_id, 'ACTIVE',
          p_rate_per_session, p_total_sessions, p_frequency, p_location, p_start_date);

  INSERT INTO "Notification" (id, "userId", category, icon, tone, title, body, tag)
  SELECT new_id(), uid, 'BOOKING', 'handshake', 'green', 'Kontrak pendampingan aktif',
         'Kontrak pendampingan untuk ' || v_child || ' (' || p_total_sessions || ' sesi) sudah aktif.', 'Kontrak'
  FROM UNNEST(ARRAY[v_parent_id, v_app."teacherUserId"]) AS uid;
END;
$$;

-- ----------------------------------------------------------------------------
-- SP3. sp_create_engagement_payment
-- orang tua membayar fee N sesi.
-- amount = tarif × N; payeeAmount = amount − komisi platform
-- (10%, atau maks 5% bila teacher sedang berlangganan Dubidu Plus). Batas bayar 24 jam (mode manual).
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_create_engagement_payment(
  p_engagement_id text,
  p_sessions      int,
  INOUT p_payment_id text DEFAULT NULL,
  INOUT p_amount     int  DEFAULT NULL,
  INOUT p_payee_amount int DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
  v_e   "Engagement"%ROWTYPE;
  v_fee numeric := 10;
BEGIN
  SELECT * INTO v_e FROM "Engagement" WHERE id = p_engagement_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Kontrak tidak ditemukan'; END IF;
  IF p_sessions <= 0 THEN RAISE EXCEPTION 'Jumlah sesi harus lebih dari 0'; END IF;

  IF EXISTS (SELECT 1 FROM "Subscription"
              WHERE "userId" = v_e."teacherUserId" AND active AND "endsAt" > now()) THEN
    v_fee := LEAST(v_fee, 5);
  END IF;

  p_amount       := v_e."ratePerSession" * p_sessions;
  p_payee_amount := ROUND(p_amount * (1 - v_fee / 100));
  p_payment_id   := new_id();

  INSERT INTO "Payment" (id, "userId", purpose, "referenceId", "invoiceNo", amount, status,
                         "payeeUserId", "payeeAmount", "expiresAt")
  VALUES (p_payment_id, v_e."parentId", 'ENGAGEMENT', v_e.id, new_invoice_no(), p_amount, 'PENDING',
          v_e."teacherUserId", p_payee_amount, now() + INTERVAL '24 hours');
END;
$$;

-- ----------------------------------------------------------------------------
-- SP4. sp_book_consultation
-- Booking konsultasi beserta tagihannya.
-- Mengunci slot dengan UPDATE bersyarat isBooked = false (mencegah dobel booking),
-- menghitung harga (diskon psikolog + promo + 20% Dubidu Plus, maks 50%),
-- membuat Consultation (PENDING_PAYMENT) + Payment (batas bayar 1 jam) + notifikasi.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_book_consultation(
  p_parent_id       text,
  p_psychologist_id text,
  p_slot_id         text,
  p_type            "ConsultationType",
  p_child_id        text DEFAULT NULL,
  p_promo_percent   int  DEFAULT 0,      -- 10 untuk kode PROMO10
  p_complaint       text DEFAULT NULL,
  INOUT p_consultation_id text DEFAULT NULL,
  INOUT p_payment_id      text DEFAULT NULL,
  INOUT p_final_price     int  DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
  v_psy      "PsychologistProfile"%ROWTYPE;
  v_start    timestamp;
  v_percent  int;
  v_discount int;
  v_plus     boolean;
BEGIN
  SELECT * INTO v_psy FROM "PsychologistProfile" WHERE id = p_psychologist_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Psikolog tidak ditemukan'; END IF;

  IF p_child_id IS NOT NULL AND NOT EXISTS (
       SELECT 1 FROM "Child" WHERE id = p_child_id AND "parentId" = p_parent_id) THEN
    RAISE EXCEPTION 'Anak bukan milik orang tua ini';
  END IF;

  -- kunci slot: hanya berhasil bila slot milik psikolog ini, belum dibooking, dan di masa depan
  UPDATE "PsychologistSlot" SET "isBooked" = true
   WHERE id = p_slot_id AND "psychologistId" = p_psychologist_id AND "isBooked" = false AND "startAt" > now()
  RETURNING "startAt" INTO v_start;
  IF v_start IS NULL THEN
    RAISE EXCEPTION 'Slot ini sudah tidak tersedia, pilih jam lain';
  END IF;

  v_plus := EXISTS (SELECT 1 FROM "Subscription" WHERE "userId" = p_parent_id AND active AND "endsAt" > now());
  v_percent  := LEAST(50, v_psy."discountPercent" + COALESCE(p_promo_percent, 0) + CASE WHEN v_plus THEN 20 ELSE 0 END);
  v_discount := ROUND(v_psy."basePrice" * v_percent / 100.0);
  p_final_price := v_psy."basePrice" - v_discount;

  p_consultation_id := new_id();
  INSERT INTO "Consultation" (id, "parentId", "psychologistId", "childId", "slotId", type, "scheduledAt",
                              "durationMin", "basePrice", discount, "promoCode", "finalPrice", status, complaint)
  VALUES (p_consultation_id, p_parent_id, p_psychologist_id, p_child_id, p_slot_id, p_type, v_start,
          v_psy."durationMinutes", v_psy."basePrice", v_discount,
          CASE WHEN p_promo_percent > 0 THEN 'PROMO10' END, p_final_price, 'PENDING_PAYMENT', p_complaint);

  p_payment_id := new_id();
  INSERT INTO "Payment" (id, "userId", purpose, "referenceId", "invoiceNo", amount, status, "expiresAt")
  VALUES (p_payment_id, p_parent_id, 'CONSULTATION', p_consultation_id, new_invoice_no(), p_final_price,
          'PENDING', now() + INTERVAL '1 hour');

  INSERT INTO "Notification" (id, "userId", category, icon, tone, title, body, tag, action, link)
  VALUES (new_id(), p_parent_id, 'BOOKING', 'timer-sand', 'red', 'Selesaikan Pembayaran Sesi',
          'Slot konsultasi akan dilepas jika belum dibayar dalam 1 jam.', 'Batas Waktu Sesi',
          'Bayar Sekarang', '/pembayaran/' || p_payment_id);
END;
$$;

-- ----------------------------------------------------------------------------
-- SP5. sp_confirm_payment
-- Konfirmasi pembayaran oleh admin.
-- Idempotent: hanya mengubah pembayaran yang belum PAID. Efek sesuai tujuan pembayaran:
--   CONSULTATION → konsultasi CONFIRMED + notifikasi psikolog
--   SUBSCRIPTION → Dubidu Plus aktif
--   ENGAGEMENT   → notifikasi "Pembayaran diterima" ke teacher
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_confirm_payment(
  p_payment_id text,
  p_admin_id   text
)
LANGUAGE plpgsql AS $$
DECLARE
  v_pay     "Payment"%ROWTYPE;
  v_psy_uid text;
BEGIN
  UPDATE "Payment"
     SET status = 'PAID', method = 'manual', "paidAt" = now(),
         "verifiedById" = p_admin_id, "verifiedAt" = now()
   WHERE id = p_payment_id AND status IN ('PENDING', 'VERIFYING')
  RETURNING * INTO v_pay;

  IF NOT FOUND THEN
    RAISE NOTICE 'Pembayaran % tidak berubah (sudah lunas / tidak menunggu konfirmasi)', p_payment_id;
    RETURN;
  END IF;

  IF v_pay.purpose = 'CONSULTATION' THEN
    UPDATE "Consultation" SET status = 'CONFIRMED' WHERE id = v_pay."referenceId";
    SELECT ps."userId" INTO v_psy_uid
      FROM "Consultation" c JOIN "PsychologistProfile" ps ON ps.id = c."psychologistId"
     WHERE c.id = v_pay."referenceId";
    INSERT INTO "Notification" (id, "userId", category, icon, tone, title, body, tag, action, link)
    VALUES (new_id(), v_psy_uid, 'BOOKING', 'calendar-check', 'blue', 'Sesi konsultasi baru',
            'Ada sesi konsultasi terkonfirmasi.', 'Jadwal Sesi', 'Lihat Detail', '/konsultasi/' || v_pay."referenceId");

  ELSIF v_pay.purpose = 'SUBSCRIPTION' THEN
    UPDATE "Subscription" SET active = true WHERE id = v_pay."referenceId";

  ELSIF v_pay.purpose = 'ENGAGEMENT' AND v_pay."payeeUserId" IS NOT NULL THEN
    INSERT INTO "Notification" (id, "userId", category, icon, tone, title, body, tag)
    VALUES (new_id(), v_pay."payeeUserId", 'BOOKING', 'cash', 'green', 'Pembayaran diterima',
            'Orang tua sudah membayar Rp' || TO_CHAR(v_pay.amount, 'FM999G999G999') || ' untuk sesi pendampingan.',
            'Invoice #' || v_pay."invoiceNo");
  END IF;

  INSERT INTO "Notification" (id, "userId", category, icon, tone, title, body, tag)
  VALUES (new_id(), v_pay."userId", 'BOOKING', 'receipt', 'green', 'Pembayaran berhasil',
          'Pembayaran ' || v_pay."invoiceNo" || ' sudah kami terima.', 'Invoice #' || v_pay."invoiceNo");
END;
$$;

-- ----------------------------------------------------------------------------
-- SP6. sp_expire_stale_payments
-- Pembersihan tagihan kedaluwarsa, dijalankan berkala.
-- Pembayaran PENDING yang lewat expiresAt → EXPIRED; bila untuk konsultasi, konsultasi
-- dibatalkan dan slot psikolog dibuka lagi. Pembayaran VERIFYING tidak disentuh.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_expire_stale_payments(INOUT p_expired_count int DEFAULT 0)
LANGUAGE plpgsql AS $$
DECLARE
  r record;
BEGIN
  p_expired_count := 0;
  FOR r IN
    UPDATE "Payment" SET status = 'EXPIRED'
     WHERE status = 'PENDING' AND "expiresAt" < now()
    RETURNING id, purpose, "referenceId"
  LOOP
    p_expired_count := p_expired_count + 1;
    IF r.purpose = 'CONSULTATION' THEN
      UPDATE "PsychologistSlot" sl SET "isBooked" = false
        FROM "Consultation" c
       WHERE c.id = r."referenceId" AND c.status = 'PENDING_PAYMENT' AND sl.id = c."slotId";
      UPDATE "Consultation" SET status = 'CANCELLED', "slotId" = NULL
       WHERE id = r."referenceId" AND status = 'PENDING_PAYMENT';
    END IF;
  END LOOP;
END;
$$;

-- ----------------------------------------------------------------------------
-- SP7. sp_submit_session_report
-- Pengisian laporan sesi oleh teacher.
-- Hanya teacher pemilik kontrak; satu report per sesi. Dalam satu transaksi:
-- sesi → DONE, SessionReport + ReportScore dibuat, orang tua mendapat notifikasi.
-- p_scores berformat JSON: [{"aspect":"Fokus","value":4}, ...]
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_submit_session_report(
  p_session_id      text,
  p_teacher_user_id text,
  p_daily_note      text,
  p_achievement     text,
  p_home_tip        text,
  p_improved        text[],
  p_attention       text[],
  p_needs_attention boolean,
  p_scores          jsonb,
  INOUT p_report_id text DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
  v_eng   "Engagement"%ROWTYPE;
  v_num   int;
  v_child text;
BEGIN
  SELECT number INTO v_num FROM "Session" WHERE id = p_session_id;
  IF v_num IS NULL THEN RAISE EXCEPTION 'Sesi tidak ditemukan'; END IF;
  SELECT e.* INTO v_eng
    FROM "Session" s JOIN "Engagement" e ON e.id = s."engagementId"
   WHERE s.id = p_session_id;
  IF v_eng."teacherUserId" <> p_teacher_user_id THEN
    RAISE EXCEPTION 'Hanya teacher pada kontrak ini yang boleh mengisi report card';
  END IF;
  IF EXISTS (SELECT 1 FROM "SessionReport" WHERE "sessionId" = p_session_id) THEN
    RAISE EXCEPTION 'Report card sesi ini sudah dikirim';
  END IF;

  UPDATE "Session" SET status = 'DONE' WHERE id = p_session_id;

  p_report_id := new_id();
  INSERT INTO "SessionReport" (id, "sessionId", "childId", "teacherUserId", "dailyNote", achievement,
                               "homeTip", improved, attention, "needsAttention")
  VALUES (p_report_id, p_session_id, v_eng."childId", p_teacher_user_id, p_daily_note, p_achievement,
          p_home_tip, p_improved, p_attention, p_needs_attention);

  INSERT INTO "ReportScore" (id, "reportId", aspect, value)
  SELECT new_id(), p_report_id, x->>'aspect', (x->>'value')::float
  FROM jsonb_array_elements(p_scores) AS x;

  SELECT name INTO v_child FROM "Child" WHERE id = v_eng."childId";
  INSERT INTO "Notification" (id, "userId", category, icon, tone, title, body, tag, action, link)
  VALUES (new_id(), v_eng."parentId", 'LAPORAN', 'clipboard-check', 'green', 'Laporan Perkembangan Baru',
          'Report Card Sesi ke-' || v_num || ' untuk ' || v_child || ' sudah dikirim.',
          'Sesi #' || v_num, 'Buka Laporan', '/report-card/' || p_report_id);
END;
$$;

-- ----------------------------------------------------------------------------
-- SP8. sp_mood_checkin
-- Check-in suasana hati dan penambahan poin Madu.
-- Satu check-in per anak per pengguna per hari (tanggal WIB). Hadiah Madu Senin→Minggu:
-- 10, 15, 20, 25, 30, 40, 100. Buku besar PointTransaction dan saldo User.points
-- diperbarui dalam transaksi yang sama sehingga selalu sinkron.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_mood_checkin(
  p_child_id text,
  p_user_id  text,
  p_mood     "Mood",
  p_note     text DEFAULT NULL,
  INOUT p_points_earned int DEFAULT NULL,
  INOUT p_new_balance   int DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
  v_today date := (now() AT TIME ZONE 'Asia/Jakarta')::date;
  v_rewards int[] := ARRAY[10, 15, 20, 25, 30, 40, 100];
BEGIN
  -- orang tua anak itu, atau teacher yang punya kontrak aktif dengan anak itu
  IF NOT EXISTS (SELECT 1 FROM "Child" WHERE id = p_child_id AND "parentId" = p_user_id)
     AND NOT EXISTS (SELECT 1 FROM "Engagement" WHERE "childId" = p_child_id
                        AND "teacherUserId" = p_user_id AND status = 'ACTIVE') THEN
    RAISE EXCEPTION 'Tidak punya akses ke anak ini';
  END IF;

  IF EXISTS (SELECT 1 FROM "MoodCheckin" WHERE "childId" = p_child_id AND "userId" = p_user_id AND date = v_today) THEN
    RAISE EXCEPTION 'Kamu sudah check-in untuk anak ini hari ini';
  END IF;

  p_points_earned := v_rewards[EXTRACT(ISODOW FROM v_today)::int];   -- ISODOW: Senin=1 … Minggu=7

  INSERT INTO "MoodCheckin" (id, "childId", "userId", date, mood, note, "pointsEarned")
  VALUES (new_id(), p_child_id, p_user_id, v_today, p_mood, p_note, p_points_earned);

  INSERT INTO "PointTransaction" (id, "userId", amount, reason)
  VALUES (new_id(), p_user_id, p_points_earned, 'checkin');

  UPDATE "User" SET points = points + p_points_earned, "updatedAt" = now()
   WHERE id = p_user_id
  RETURNING points INTO p_new_balance;
END;
$$;
