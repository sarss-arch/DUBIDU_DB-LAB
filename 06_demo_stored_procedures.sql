-- ============================================================================
--  DUBIDU FINPRO — 3. DEMO STORED PROCEDURE
--  Cara pakai di pgAdmin: BLOK satu langkah (dari "SEBELUM" sampai "SESUDAH"), lalu F5 / ▶,
--  atau blok satu baris saja. Hasil SELECT/CALL muncul di tab "Data Output";
--  pesan GAGAL (aturan bisnis yang menolak) muncul di tab "Messages".
--
--  PENTING: procedure MENGUBAH data. Jalankan berurutan dari atas sekali saja.
--  Mau mengulang demo dari awal? Buat ulang database, lalu jalankan file 01 sampai 04.
-- ============================================================================


-- ======================= SP1 sp_verify_teacher =============================
-- Admin memverifikasi Sarah Putri: status teacher + semua dokumen jadi VERIFIED,
-- lalu Sarah mendapat notifikasi.
-- SEBELUM
SELECT u."fullName", tp."verificationStatus"
  FROM "TeacherProfile" tp JOIN "User" u ON u.id = tp."userId" WHERE u.id = 'u_sarah';

CALL sp_verify_teacher('u_sarah', 'VERIFIED');

-- SESUDAH
SELECT u."fullName", tp."verificationStatus", tp."verifiedAt"
  FROM "TeacherProfile" tp JOIN "User" u ON u.id = tp."userId" WHERE u.id = 'u_sarah';
SELECT type, status FROM "TeacherDocument" WHERE "teacherId" = 'tp_sarah' ORDER BY type;
SELECT title, body FROM "Notification" WHERE "userId" = 'u_sarah';


-- ======================= SP2 sp_create_engagement ==========================
-- (a) DITOLAK: pengajuan app3 masih PENDING → lihat tab Messages
DO $$ DECLARE v_id text; BEGIN
  CALL sp_create_engagement('app3', 140000, 8, '2x seminggu', 'TK Tunas Batu', '2026-12-08', v_id);
EXCEPTION WHEN others THEN RAISE NOTICE 'GAGAL: %', SQLERRM; END $$;

-- (b) Larasati menerima pengajuan, lalu kontrak dibuat (hasil: id engagement baru)
UPDATE "Application" SET status = 'ACCEPTED', "respondedAt" = now() WHERE id = 'app3';
CALL sp_create_engagement('app3', 140000, 8, '2x seminggu (Selasa & Jumat)', 'TK Tunas Batu', '2026-12-08', NULL);

-- SESUDAH
SELECT c.name AS child, t."fullName" AS teacher, e.status, e."ratePerSession", e."totalSessions", e.location
  FROM "Engagement" e JOIN "Child" c ON c.id = e."childId" JOIN "User" t ON t.id = e."teacherUserId"
 WHERE e."applicationId" = 'app3';


-- ======================= SP3 sp_create_engagement_payment ==================
-- Mama Dimas membayar 4 sesi: amount = 4 × 140.000; teacher menerima 90% (komisi 10%)
DO $$ DECLARE v_eng text; v_id text; v_amt int; v_payee int; BEGIN
  SELECT id INTO v_eng FROM "Engagement" WHERE "applicationId" = 'app3';
  CALL sp_create_engagement_payment(v_eng, 4, v_id, v_amt, v_payee);
  RAISE NOTICE 'payment=% amount=% payeeAmount=% komisi=%', v_id, v_amt, v_payee, v_amt - v_payee;
END $$;

-- SESUDAH
SELECT purpose, amount, "payeeAmount", amount - "payeeAmount" AS commission, status
  FROM "Payment" WHERE "referenceId" = (SELECT id FROM "Engagement" WHERE "applicationId" = 'app3');


-- ======================= SP4 sp_book_consultation ==========================
-- (a) Devi booking psikolog Amanda di slot sl2 (hasil: id konsultasi, id payment, harga akhir)
CALL sp_book_consultation('u_devi', 'ps_amanda', 'sl2', 'VIDEO', 'ch_elisya', 0, 'Kontrol lanjutan sensori', NULL, NULL, NULL);

SELECT c."basePrice", c.discount, c."finalPrice", c.status, sl."isBooked"
  FROM "Consultation" c JOIN "PsychologistSlot" sl ON sl.id = c."slotId" WHERE c."slotId" = 'sl2';

-- (b) DITOLAK: Rina mencoba slot yang sama → lihat tab Messages
DO $$ DECLARE a text; b text; c int; BEGIN
  CALL sp_book_consultation('u_rina', 'ps_amanda', 'sl2', 'CALL', 'ch_kenneth', 10, NULL, a, b, c);
EXCEPTION WHEN others THEN RAISE NOTICE 'GAGAL: %', SQLERRM; END $$;


-- ======================= SP5 sp_confirm_payment ============================
-- Admin mengonfirmasi bukti transfer pay4 → payment PAID, konsultasi CONFIRMED
-- SEBELUM
SELECT p.status AS payment_status, c.status AS consultation_status
  FROM "Payment" p JOIN "Consultation" c ON c.id = p."referenceId" WHERE p.id = 'pay4';

CALL sp_confirm_payment('pay4', 'u_admin');

-- SESUDAH
SELECT p.status AS payment_status, p."verifiedById", c.status AS consultation_status
  FROM "Payment" p JOIN "Consultation" c ON c.id = p."referenceId" WHERE p.id = 'pay4';

-- Dipanggil lagi: tidak error dan tidak dobel (idempotent)
CALL sp_confirm_payment('pay4', 'u_admin');


-- ======================= SP6 sp_expire_stale_payments ======================
-- Payment PENDING yang lewat batas waktu jadi EXPIRED (slot psikolog dilepas lagi)
-- SEBELUM
SELECT id, purpose, status, "expiresAt" FROM "Payment" WHERE status = 'PENDING' ORDER BY "expiresAt";

CALL sp_expire_stale_payments(NULL);

-- SESUDAH
SELECT id, purpose, status FROM "Payment" WHERE id = 'pay5';


-- ======================= SP7 sp_submit_session_report ======================
-- (a) DITOLAK: Nielsen bukan teacher di kontrak Elisya → lihat tab Messages
DO $$ DECLARE r text; BEGIN
  CALL sp_submit_session_report('s1_3', 'u_nielsen', 'x', NULL, NULL, ARRAY[]::text[], ARRAY[]::text[], false, '[]', r);
EXCEPTION WHEN others THEN RAISE NOTICE 'GAGAL: %', SQLERRM; END $$;

-- (b) Kak Pras mengisi laporan sesi 3 Elisya (+3 skor aspek, sesi jadi COMPLETED, notifikasi ke Devi)
CALL sp_submit_session_report('s1_3', 'u_pras',
  'Elisya mampu mengikuti pelajaran 25 menit tanpa distraksi.', 'Fokus 25 menit', 'Pertahankan jadwal tidur',
  ARRAY['Fokus Belajar'], ARRAY['Transisi antar kegiatan'], false,
  '[{"aspect":"Fokus","value":4.5},{"aspect":"Sosial","value":4},{"aspect":"Regulasi Emosi","value":3.5}]', NULL);

-- SESUDAH
SELECT s.number, s.status, r."dailyNote", (SELECT COUNT(*) FROM "ReportScore" WHERE "reportId" = r.id) AS scores
  FROM "Session" s JOIN "SessionReport" r ON r."sessionId" = s.id WHERE s.id = 's1_3';
SELECT title, body FROM "Notification"
 WHERE "userId" = 'u_devi' AND category = 'LAPORAN' ORDER BY "createdAt" DESC LIMIT 1;


-- ======================= SP8 sp_mood_checkin ===============================
-- Devi check-in mood Elisya hari ini → dapat Madu sesuai hari (Senin 10 … Minggu 100)
-- SEBELUM
SELECT points FROM "User" WHERE id = 'u_devi';

CALL sp_mood_checkin('ch_elisya', 'u_devi', 'SENANG', 'Semangat ke sekolah', NULL, NULL);

-- (b) DITOLAK: check-in kedua di hari yang sama → lihat tab Messages
DO $$ DECLARE a int; b int; BEGIN
  CALL sp_mood_checkin('ch_elisya', 'u_devi', 'TENANG', NULL, a, b);
EXCEPTION WHEN others THEN RAISE NOTICE 'GAGAL: %', SQLERRM; END $$;

-- SESUDAH: saldo Madu user harus sama dengan total buku besar PointTransaction
SELECT u.points AS saldo_user,
       (SELECT SUM(amount) FROM "PointTransaction" WHERE "userId" = u.id) AS total_buku_besar
  FROM "User" u WHERE u.id = 'u_devi';
