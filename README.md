# DUBIDU Database

Rancangan database PostgreSQL untuk DUBIDU, platform yang menghubungkan orang tua anak berkebutuhan khusus dengan shadow teacher dan psikolog.

Final Project COMP6852004 Database Technology, BINUS @Malang.

Repository ini khusus berisi bagian database: struktur tabel, data contoh, view, stored procedure, dan ERD. Kode aplikasi tidak disertakan.

## Isi

| File | Isi |
|---|---|
| `01_schema.sql` | 25 entitas utama dan 2 tabel pendukung (`MatchSkip`, `PostLike`), constraint, dan index |
| `02_sample_data.sql` | Data contoh |
| `03_views.sql` | 8 view |
| `04_stored_procedures.sql` | 8 stored procedure |
| `05_demo_views.sql` | Contoh query untuk setiap view |
| `06_demo_stored_procedures.sql` | Contoh pemanggilan procedure, termasuk kasus yang ditolak |
| `erd/` | ERD tahap 1NF, 2NF, 3NF, dan hasil akhir |

## Cara menjalankan

Kebutuhan: PostgreSQL 15 atau lebih baru.

1. Buat database kosong bernama `dubidu_lab`.
2. Buka Query Tool pgAdmin di database itu.
3. Jalankan file `01` sampai `04` secara berurutan.
4. Coba query di file `05` dan `06`.

Lewat terminal:

```bash
createdb dubidu_lab
for f in 01_schema 02_sample_data 03_views 04_stored_procedures; do
  psql -d dubidu_lab -v ON_ERROR_STOP=1 -f "$f.sql"
done
```

## ERD hasil akhir

![ERD hasil akhir](erd/erd-final.png)

## Catatan data

Semua orang, kontak, dan transaksi di `02_sample_data.sql` adalah data fiktif. Beberapa nama dan alamat email berbeda dari contoh di laporan.
