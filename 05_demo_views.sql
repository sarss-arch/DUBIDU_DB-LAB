-- ============================================================================
--  DUBIDU FINPRO — 2. DEMO VIEW
--  Cara pakai di pgAdmin: BLOK (highlight) satu query, lalu tekan F5 / ▶.
--  Kalau seluruh file dijalankan sekaligus, pgAdmin hanya menampilkan hasil query terakhir.
--  Semua view hanya membaca data, jadi boleh dijalankan berulang kali.
-- ============================================================================

-- [V1] Kartu ringkasan di dashboard admin
SELECT * FROM vw_admin_dashboard_stats;

-- [V2] Antrian verifikasi shadow teacher (Sarah masih PENDING, 2 dokumen belum dicek)
SELECT * FROM vw_teacher_verification_queue;

-- [V3] Smart matching: skor = 75% keahlian + 15% rating + 10% lokasi
SELECT * FROM vw_smart_matching_score;

--      contoh: rekomendasi teacher terbaik untuk Elisya
SELECT teacher_name, skill_score, rating_score, distance_km, location_score, match_score
  FROM vw_smart_matching_score
 WHERE child_name = 'Elisya'
 ORDER BY rank_for_child;

-- [V4] Progres kontrak pendampingan (sesi selesai / total, sesi berikutnya, total dibayar)
SELECT * FROM vw_engagement_progress;

-- [V5] Pendapatan teacher per bulan + komisi platform (10%, atau 5% kalau Dubidu Plus)
SELECT * FROM vw_teacher_monthly_earnings;

-- [V6] Antrian bukti transfer yang menunggu dicek admin (status VERIFYING)
SELECT * FROM vw_payment_verification_queue;

-- [V7] Rata-rata skor perkembangan anak per bulan per aspek
SELECT * FROM vw_child_progress_monthly;

-- [V8] Slot psikolog yang masih bisa dibooking (+ harga setelah diskon)
SELECT * FROM vw_psychologist_available_slots;

-- Bonus: melihat definisi SQL sebuah view langsung dari katalog PostgreSQL
SELECT pg_get_viewdef('vw_smart_matching_score'::regclass, true);
