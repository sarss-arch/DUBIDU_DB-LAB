-- DUBIDU - Database Technology Lab
-- 2. Data contoh. Seluruh orang, kontak, dan transaksi di file ini FIKTIF.
-- Waktu disimpan dalam UTC (WIB = UTC + 7).

BEGIN;

-- ---------------------------------------------------------------- USER
INSERT INTO "User" (id, role, "fullName", nickname, email, phone, "passwordHash", domicile, latitude, longitude, points, "updatedAt") VALUES
('u_admin',   'ADMIN',        'Admin Dubidu',                    NULL,       'admin@example.com',     NULL,           'hash-contoh', NULL,                   NULL,    NULL,     0,  now()),
('u_devi',    'PARENT',       'Devi Anggraini',                  'Devi',     'devi@example.com',      '081200000001', 'hash-contoh',  'Lowokwaru, Malang',    -7.9450, 112.6180, 0,  now()),
('u_rina',    'PARENT',       'Rina Hartono',                    'Rina',     'rina@example.com',      '081200000002', 'hash-contoh',  'Klojen, Malang',       -7.9800, 112.6300, 0,  now()),
('u_mdimas',  'PARENT',       'Mama Dimas',                      'Mama Dimas','mamadimas@example.com', '081200000003', 'hash-contoh',    'Batu, Jawa Timur',     -7.8700, 112.5250, 0,  now()),
('u_pras',    'TEACHER',      'Prasetyo Wibowo',                 'Pras',     'pras@example.com',      '081300000001', 'hash-contoh',  'Lowokwaru, Malang',    -7.9500, 112.6150, 0,  now()),
('u_nielsen', 'TEACHER',      'Nielsen Dave',                    'Nielsen',  'nielsen@example.com',   '081300000002', 'hash-contoh',  'Sukun, Malang',        -8.0000, 112.6200, 0,  now()),
('u_laras',   'TEACHER',      'Larasati Putri',                'Larasati', 'larasati@example.com',  '081300000003', 'hash-contoh', 'Blimbing, Malang',     -7.9400, 112.6500, 0,  now()),
('u_sarah',   'TEACHER',      'Sarah Putri',                     'Sarah',    'sarah@example.com',     '081300000004', 'hash-contoh', 'Surabaya, Jawa Timur', -7.2575, 112.7521, 0,  now()),
('u_amanda',  'PSYCHOLOGIST', 'Amanda Putri, M.Psi., Psikolog',  NULL,       'amanda@example.com',    NULL,           'hash-contoh',   'Malang',               NULL,    NULL,     0,  now()),
('u_andi',    'PSYCHOLOGIST', 'Dr. Andi Pratama',                NULL,       'psikolog@example.com',  NULL,           'hash-contoh',  'Malang',               NULL,    NULL,     0,  now());

-- ---------------------------------------------------------------- PROFIL TEACHER & PSIKOLOG
INSERT INTO "TeacherProfile" (id, "userId", title, headline, education, "experienceYears", "childAgeMin", "childAgeMax", "pricePerSession", availability, area, "verificationStatus", "verifiedAt", rating, "reviewCount", "updatedAt") VALUES
('tp_pras',    'u_pras',    'S.Pd',  'Shadow Teacher PLB • Autisme & ADHD', 'S1 Pendidikan Luar Biasa – UNESA', 5, 4, 12, 150000, 'Senin–Jumat, pagi', 'Lowokwaru', 'VERIFIED', '2026-10-01', 5.0, 1, now()),
('tp_nielsen', 'u_nielsen', 'S.Pd',  'Spesialis ADHD & Speech Delay',       'S1 PG-PAUD – UM',                  3, 3, 10, 125000, 'Senin–Sabtu, sore', 'Sukun',     'VERIFIED', '2026-10-05', 4.0, 1, now()),
('tp_laras',   'u_laras',   'S.Psi', 'ADHD & Sensorik',                     'S1 Psikologi – UB',                4, 4, 12, 140000, 'Selasa–Sabtu',      'Blimbing',  'VERIFIED', '2026-10-10', 0,   0, now()),
('tp_sarah',   'u_sarah',   'S.Pd',  'Autism Spectrum & Interaksi Sosial',  'S1 PLB – UNESA',                   2, 4, 9,  110000, 'Senin–Jumat',       'Surabaya',  'PENDING',  NULL,         0,   0, now());

INSERT INTO "TeacherSkill" ("teacherId", skill, "selfLevel", level, "adminAdjusted", "updatedAt") VALUES
('tp_pras','AUTISM',90,90,false,now()), ('tp_pras','ADHD',85,80,true,now()), ('tp_pras','SOCIAL',80,80,false,now()), ('tp_pras','SPEECH',60,60,false,now()),
('tp_nielsen','ADHD',90,90,false,now()), ('tp_nielsen','SPEECH',85,85,false,now()), ('tp_nielsen','COMMUNICATION',80,80,false,now()),
('tp_laras','ADHD',80,80,false,now()), ('tp_laras','SENSORY',90,90,false,now()), ('tp_laras','SOCIAL',70,70,false,now()),
('tp_sarah','AUTISM',85,85,false,now()), ('tp_sarah','SOCIAL',85,85,false,now());

INSERT INTO "TeacherDocument" (id, "teacherId", type, url, status, note) VALUES
('doc1','tp_pras','IJAZAH','https://example.com/files/doc/pras-ijazah.pdf','VERIFIED',NULL),
('doc2','tp_pras','SERTIFIKAT','https://example.com/files/doc/pras-sertifikat.pdf','VERIFIED',NULL),
('doc3','tp_sarah','KTP','https://example.com/files/doc/sarah-ktp.jpg','PENDING',NULL),
('doc4','tp_sarah','IJAZAH','https://example.com/files/doc/sarah-ijazah.pdf','PENDING',NULL);

INSERT INTO "PsychologistProfile" (id, "userId", title, place, "experienceYears", badge, tags, categories, "basePrice", "discountPercent", "durationMinutes", rating, "reviewCount") VALUES
('ps_amanda','u_amanda','Psikolog Anak & Sensori','RSIA Bunda Jakarta',3,'Top Rated',ARRAY['Anak & Remaja','ADHD & Sensori'],ARRAY['ADHD'],160000,20,45,4.9,34),
('ps_andi','u_andi','Psikolog Klinis Anak','Klinik Tumbuh Kembang Malang',8,'Dubidu Expert',ARRAY['Asesmen Awal','ADHD','Konseling Ortu'],ARRAY['ADHD','Autisme','Speech Delay'],175000,10,60,4.9,58);

-- ---------------------------------------------------------------- KEBUTUHAN & ANAK
INSERT INTO "NeedOption" (id, category, skill, label, "order") VALUES
('no_speech',  'KOMUNIKASI','SPEECH','Speech delay',0),
('no_instr',   'KOMUNIKASI','COMMUNICATION','Kesulitan memahami instruksi',1),
('no_focus',   'PERILAKU','ADHD','Sulit fokus & konsentrasi',0),
('no_tantrum', 'PERILAKU','ADHD','Tantrum / ledakan emosi',1),
('no_friend',  'SOSIAL','SOCIAL','Sulit berinteraksi dengan teman',0),
('no_eye',     'SOSIAL','AUTISM','Kurang kontak mata',1),
('no_read',    'AKADEMIK','ACADEMIC','Kesulitan membaca & menulis',0),
('no_sound',   'SENSORIK','SENSORY','Sensitif terhadap suara',0);

INSERT INTO "Child" (id, "parentId", name, "fullName", "birthDate", gender, "schoolLevel", grade, "schoolName", domicile, diagnosis, "updatedAt") VALUES
('ch_elisya', 'u_devi',   'Elisya',  'Elisya Anggraini', '2016-04-12','FEMALE','SD','4','SDN Klojen 01','Malang','ADHD & Regulasi Sensori',now()),
('ch_kenneth','u_rina',   'Kenneth', 'Kenneth Hartono', '2019-02-14','MALE',  'TK','TK B','TK Permata','Malang','Speech delay',now()),
('ch_dimas',  'u_mdimas', 'Dimas',   'Dimas Arya',      '2019-05-05','MALE',  'TK','TK B','TK Tunas Batu','Batu','Autisme ringan',now());

INSERT INTO "ChildNeed" ("childId","needOptionId") VALUES
('ch_elisya','no_focus'),('ch_elisya','no_sound'),('ch_elisya','no_tantrum'),
('ch_kenneth','no_speech'),('ch_kenneth','no_instr'),
('ch_dimas','no_eye'),('ch_dimas','no_friend');

INSERT INTO "TeacherSpecialization" ("teacherId","needOptionId") VALUES
('tp_pras','no_eye'),('tp_pras','no_focus'),('tp_pras','no_friend'),
('tp_nielsen','no_focus'),('tp_nielsen','no_speech'),('tp_nielsen','no_instr'),
('tp_laras','no_focus'),('tp_laras','no_sound'),
('tp_sarah','no_eye'),('tp_sarah','no_friend');

-- ---------------------------------------------------------------- PENGAJUAN → KONTRAK → SESI → REPORT
INSERT INTO "Application" (id, "childId", "teacherUserId", "initiatedBy", status, message, "matchScore", "createdAt", "respondedAt") VALUES
('app1','ch_elisya','u_pras','PARENT','ACCEPTED','Halo Kak Pras, Elisya butuh pendampingan di kelas.',88,'2026-10-20 02:00','2026-10-20 05:00'),
('app2','ch_kenneth','u_nielsen','TEACHER','ACCEPTED','Saya berpengalaman menangani speech delay.',90,'2026-10-22 03:00','2026-10-22 09:00'),
('app3','ch_dimas','u_laras','PARENT','PENDING',NULL,71,'2026-12-02 04:00',NULL);

INSERT INTO "Engagement" (id, "applicationId", "childId", "teacherUserId", "parentId", status, "ratePerSession", "totalSessions", frequency, location, phase, "startDate", "endDate") VALUES
('eng1','app1','ch_elisya','u_pras','u_devi','ACTIVE',150000,8,'2x seminggu (Senin & Kamis)','SDN Klojen 01, Kota Malang','Fase Adaptasi','2026-11-02','2026-12-31'),
('eng2','app2','ch_kenneth','u_nielsen','u_rina','ACTIVE',125000,4,'1x seminggu (Sabtu)','Rumah (Klojen)','Target Bulan 1','2026-11-07','2026-11-28');

INSERT INTO "Session" (id, "engagementId", number, "startAt", "endAt", location, status) VALUES
('s1_1','eng1',1,'2026-11-02 01:00','2026-11-02 04:00','SDN Klojen 01','DONE'),
('s1_2','eng1',2,'2026-11-05 01:00','2026-11-05 04:00','SDN Klojen 01','DONE'),
('s1_3','eng1',3,'2026-12-07 01:00','2026-12-07 04:00','SDN Klojen 01','SCHEDULED'),
('s2_1','eng2',1,'2026-11-07 02:00','2026-11-07 04:00','Rumah (Klojen)','DONE'),
('s2_2','eng2',2,'2026-12-05 02:00','2026-12-05 04:00','Rumah (Klojen)','SCHEDULED');

INSERT INTO "SessionReport" (id, "sessionId", "childId", "teacherUserId", "dailyNote", achievement, "homeTip", improved, attention, "needsAttention", "createdAt") VALUES
('rep1','s1_1','ch_elisya','u_pras','Elisya mulai beradaptasi dengan rutinitas kelas.','Duduk tenang 15 menit','Gunakan timer visual saat belajar',ARRAY['Fokus Belajar'],ARRAY['Regulasi Emosi (Suara Bel)'],true,'2026-11-02 05:00'),
('rep2','s1_2','ch_elisya','u_pras','Fokus meningkat, tantrum berkurang.','Menyelesaikan 2 lembar kerja','Beri pujian spesifik',ARRAY['Fokus Belajar','Kontak Mata Spontan'],ARRAY[]::text[],false,'2026-11-05 05:00'),
('rep3','s2_1','ch_kenneth','u_nielsen','Kenneth mau menirukan 10 kata baru.','Meniru kata 2 suku kata','Bacakan buku bergambar 10 menit',ARRAY['Komunikasi'],ARRAY[]::text[],false,'2026-11-07 05:00');

INSERT INTO "ReportScore" (id, "reportId", aspect, value) VALUES
('sc1','rep1','Fokus',3),('sc2','rep1','Sosial',3.5),('sc3','rep1','Regulasi Emosi',2.5),
('sc4','rep2','Fokus',4),('sc5','rep2','Sosial',3.5),('sc6','rep2','Regulasi Emosi',3.5),
('sc7','rep3','Komunikasi',3),('sc8','rep3','Sosial',3);

INSERT INTO "Review" (id, "authorId", "targetUserId", rating, comment) VALUES
('rv1','u_devi','u_pras',5,'Kak Pras sabar dan laporannya detail.'),
('rv2','u_rina','u_nielsen',4,'Kenneth jadi lebih berani bicara.');

-- ---------------------------------------------------------------- KONSULTASI PSIKOLOG
INSERT INTO "PsychologistSlot" (id, "psychologistId", "startAt", "isBooked") VALUES
('sl1','ps_amanda','2026-11-20 02:00',true),
('sl2','ps_amanda',(CURRENT_DATE + 7) + TIME '02:00',false),   -- selalu 7 hari ke depan (09:00 WIB)
('sl3','ps_amanda',(CURRENT_DATE + 7) + TIME '04:00',false),   -- 11:00 WIB
('sl4','ps_andi','2026-12-08 03:00',true),
('sl5','ps_andi',(CURRENT_DATE + 6) + TIME '03:00',false);     -- 10:00 WIB

INSERT INTO "Consultation" (id, "parentId", "psychologistId", "childId", "slotId", type, "scheduledAt", "durationMin", "basePrice", discount, "promoCode", "finalPrice", status, complaint, observation, recommendation, "followUp", "meetingProvider", "meetingUrl") VALUES
('cs1','u_devi','ps_amanda','ch_elisya','sl1','VIDEO','2026-11-20 02:00',45,160000,32000,NULL,128000,'COMPLETED','Elisya sering tantrum saat mendengar bel sekolah.','Hipersensitivitas auditori.','Latihan desensitisasi bertahap & earmuff.','Evaluasi 1 bulan lagi','daily','https://example.com/meet/cs1'),
('cs2','u_rina','ps_andi','ch_kenneth','sl4','CALL','2026-12-08 03:00',60,175000,35000,'PROMO10',140000,'PENDING_PAYMENT','Kenneth belum lancar bicara di usia 7 tahun.',NULL,NULL,NULL,NULL,NULL);

-- ---------------------------------------------------------------- PEMBAYARAN & LANGGANAN
INSERT INTO "PaymentMethod" (id, type, label, "bankName", "accountNumber", "accountName", "qrImageUrl", instructions, active, "order") VALUES
('pm_qris','QRIS','QRIS GoPay DUBIDU',NULL,NULL,'DUBIDU','https://example.com/files/qris/gopay.png','Scan QR lalu transfer tepat sesuai nominal',true,0),
('pm_bca','BANK_TRANSFER','Transfer BCA','BCA','1234567890','Rekening Contoh',NULL,'Transfer tepat sampai 3 digit terakhir',true,1);

INSERT INTO "Subscription" (id, "userId", plan, price, "startsAt", "endsAt", active) VALUES
('sub1','u_devi','MONTHLY',49000,'2026-12-03 00:00','2027-01-03 00:00',false);

INSERT INTO "Payment" (id, "userId", purpose, "referenceId", "invoiceNo", amount, status, method, "payeeUserId", "payeeAmount", "paidAt", "expiresAt", "uniqueCode", "amountDue", "manualMethodId", "proofUrl", "proofSenderName", "proofSubmittedAt", "verifiedById", "verifiedAt", "createdAt") VALUES
('pay1','u_devi','CONSULTATION','cs1','DUB-MH1A2B101',128000,'PAID','manual',NULL,NULL,'2026-11-18 03:10','2026-11-19 03:00',101,128101,'pm_qris','https://example.com/files/bukti/pay1.jpg','Devi Anggraini','2026-11-18 03:05','u_admin','2026-11-18 03:10','2026-11-18 03:00'),
('pay2','u_devi','ENGAGEMENT','eng1','DUB-MH1A2C202',600000,'PAID','manual','u_pras',540000,'2026-11-01 08:00','2026-11-02 07:00',202,600202,'pm_bca','https://example.com/files/bukti/pay2.jpg','Devi Anggraini','2026-11-01 07:30','u_admin','2026-11-01 08:00','2026-11-01 07:00'),
('pay3','u_rina','ENGAGEMENT','eng2','DUB-MH1A2D303',250000,'PAID','manual','u_nielsen',225000,'2026-11-06 10:00','2026-11-07 09:00',303,250303,'pm_qris','https://example.com/files/bukti/pay3.jpg','Rina Hartono','2026-11-06 09:40','u_admin','2026-11-06 10:00','2026-11-06 09:00'),
('pay4','u_rina','CONSULTATION','cs2','DUB-MH1A2E404',140000,'VERIFYING',NULL,NULL,NULL,NULL,'2026-12-04 03:00',404,140404,'pm_bca','https://example.com/files/bukti/pay4.jpg','Rina Hartono','2026-12-03 03:20',NULL,NULL,'2026-12-03 03:00'),
('pay5','u_devi','SUBSCRIPTION','sub1','DUB-MH1A2F505',49000,'PENDING',NULL,NULL,NULL,NULL,'2026-12-03 01:00',505,49505,NULL,NULL,NULL,NULL,NULL,NULL,'2026-12-03 00:00'),
('pay6','u_devi','ENGAGEMENT','eng1','DUB-MH1A2G606',600000,'PAID','manual','u_pras',540000,'2026-12-01 08:00','2026-12-02 07:00',606,600606,'pm_bca','https://example.com/files/bukti/pay6.jpg','Devi Anggraini','2026-12-01 07:30','u_admin','2026-12-01 08:00','2026-12-01 07:00');

-- ---------------------------------------------------------------- KOMUNITAS
INSERT INTO "CommunityPost" (id, "authorId", text, topic, photos, "createdAt") VALUES
('post1','u_devi','Ada yang punya tips mengatasi anak takut suara bel sekolah?','ADHD',ARRAY[]::text[],'2026-11-25 12:00'),
('post2','u_rina','Kenneth hari ini pertama kali memanggil "Mama" dengan jelas!','Speech Delay',ARRAY['https://example.com/files/post/kenneth.jpg'],'2026-11-28 08:00');

INSERT INTO "PostComment" (id, "postId", "authorId", text, "createdAt") VALUES
('cm1','post1','u_laras','Coba earmuff dan latihan desensitisasi bertahap, Bun.','2026-11-25 13:00'),
('cm2','post2','u_devi','Ikut senang, Bun! 🥰','2026-11-28 09:00');

-- ---------------------------------------------------------------- NOTIFIKASI, CHECK-IN, MADU
INSERT INTO "Notification" (id, "userId", category, icon, tone, title, body, tag, action, link, "readAt", "createdAt") VALUES
('nt1','u_devi','LAPORAN','clipboard-check','green','Laporan Perkembangan Baru','Report Card Sesi ke-2 untuk Elisya sudah dikirim.','Sesi #2','Buka Laporan','/report-card/rep2','2026-11-05 06:00','2026-11-05 05:00'),
('nt2','u_rina','BOOKING','timer-sand','red','Selesaikan Pembayaran Sesi','Slot konsultasi Dr. Andi Pratama 8 Des pukul 10:00 akan dilepas jika belum dibayar.','Batas Waktu Sesi','Bayar Sekarang','/pembayaran/pay4',NULL,'2026-12-03 03:00'),
('nt3','u_pras','BOOKING','cash','green','Pembayaran diterima','Orang tua sudah membayar Rp600.000 untuk sesi pendampingan.','Invoice #DUB-MH1A2G606',NULL,NULL,NULL,'2026-12-01 08:00');

INSERT INTO "MoodCheckin" (id, "childId", "userId", date, mood, note, "pointsEarned", "createdAt") VALUES
('mc1','ch_elisya','u_devi','2026-11-30','SENANG','Bangun pagi tanpa rewel',100,'2026-11-30 01:00'),
('mc2','ch_elisya','u_devi','2026-12-01','TENANG',NULL,10,'2026-12-01 01:00'),
('mc3','ch_elisya','u_devi','2026-12-02','REWEL','Kurang tidur',15,'2026-12-02 01:00'),
('mc4','ch_kenneth','u_rina','2026-12-02','SENANG',NULL,15,'2026-12-02 02:00');

INSERT INTO "PointTransaction" (id, "userId", amount, reason, "createdAt") VALUES
('pt1','u_devi',100,'checkin','2026-11-30 01:00'),
('pt2','u_devi',10,'checkin','2026-12-01 01:00'),
('pt3','u_devi',15,'checkin','2026-12-02 01:00'),
('pt4','u_rina',15,'checkin','2026-12-02 02:00');

-- saldo Madu = jumlah buku besar 
UPDATE "User" u SET points = t.total
FROM (SELECT "userId", SUM(amount) total FROM "PointTransaction" GROUP BY "userId") t
WHERE t."userId" = u.id;

COMMIT;
