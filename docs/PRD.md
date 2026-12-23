# PRD — BookVault

## 1. Ringkasan

BookVault adalah aplikasi web full-stack untuk pencatatan peminjaman buku
perpustakaan sekolah. Aplikasi ini menggantikan pencatatan manual (buku tulis / spreadsheet)
yang lambat, rawan hilang, dan sulit ditelusuri, dengan katalog buku yang bisa dicari,
peminjaman yang tercatat per pengguna, dan daftar keterlambatan yang jelas bagi petugas.

> **Amendemen platform (23 Des 2026):** client utama adalah aplikasi mobile **Flutter (Dart)**,
> Android-first, mengikuti pola aplikasi FadeIn milik penulis. Backend Express + Prisma +
> PostgreSQL tidak berubah. Client web React lama dipensiunkan setelah paritas katalog
> tercapai, dan autentikasi mobile memakai JWT Bearer yang disimpan di secure storage
> (bukan cookie session).

## 2. Persona Pengguna

### Siswa (Student)
- Mencari buku berdasarkan judul atau penulis.
- Melihat sisa salinan yang tersedia sebelum meminjam.
- Meminjam buku (maksimal 3 pinjaman aktif), melihat tenggat pengembalian miliknya sendiri,
  dan mengembalikan buku.
- Melihat riwayat pinjaman dan denda miliknya sendiri. Data pengguna lain tidak pernah terlihat.

### Admin / Petugas Perpustakaan (Admin)
- Mengelola katalog: menambah buku baru, mengubah data buku, dan menambah salinan.
- Melihat semua pinjaman aktif beserta daftar yang melewati tenggat (overdue).
- Mencatat pengembalian termasuk untuk pinjaman siswa mana pun.
- Melihat denda keterlambatan yang tercatat pada tiap pengembalian.

## 3. Alur Utama Pengguna

1. Siswa membuka katalog, mencari buku, dan melihat sisa salinan yang tersedia.
2. Siswa menekan pinjam → salinan berkurang satu, record pinjaman tercipta dengan tenggat +7 hari.
3. Siswa mengembalikan buku → salinan bertambah kembali, record ditandai selesai, dan
   keterlambatan (jika ada) dihitung menjadi denda Rp1.000 per hari telat.
4. Admin memantau daftar pinjaman aktif dan overdue dari panel admin, lalu menindaklanjuti
   pengembalian yang belum tercatat.

## 4. Aturan Bisnis

| Aturan | Nilai default |
|---|---|
| Durasi pinjam | 7 hari sejak peminjaman |
| Maksimal pinjaman aktif per siswa | 3 buku |
| Pinjam buku yang sama | Ditolak selama pinjaman sebelumnya belum kembali |
| Salinan tersedia | Total salinan dikurangi pinjaman aktif; pinjam ditolak bila habis |
| Denda keterlambatan | Rp1.000 per hari melewati tenggat, tercatat saat buku kembali |
| Siapa boleh pinjam | Semua pengguna terdaftar (role Student) |
| Siapa boleh kelola katalog | Admin saja |

## 5. Ruang Lingkup

### Termasuk (MVP)
- Client mobile Flutter (Android-first) yang berbicara ke API yang sama.
- Akun pengguna dengan login JWT (token di secure storage), role Student/Admin.
- Katalog buku yang bisa dicari (judul/penulis) dengan status ketersediaan salinan.
- Peminjaman dan pengembalian buku dengan tenggat dan denda keterlambatan.
- Panel admin: kelola buku & salinan, daftar semua pinjaman, daftar overdue.
- Riwayat pinjaman milik sendiri, termasuk denda yang tercatat.

### Di luar scope (Non-Goals)
- Pembayaran denda secara online.
- Pemindaian barcode/QR fisik untuk buku.
- Antrean reservasi buku yang sedang habis.
- E-book / pembaca dokumen digital.
- Notifikasi email atau push.

## 6. Kebutuhan Non-Fungsional

- Setiap pengguna hanya dapat melihat dan mengubah data miliknya sendiri; isolasi data
  ditegakkan di server lewat `userId`, bukan hanya disembunyikan di UI.
- Aksi yang mengubah data wajib menghasilkan umpan balik terlihat (sukses/gagal), tidak ada kegagalan senyap.
- Validasi input di server (`Zod`), semua URL eksternal divalidasi protokol `http(s)`.
- Target sentuh ≥ 40px, kontras teks ≥ 4.5:1, navigasi keyboard penuh.
- Test route server tanpa membutuhkan database hidup (repository terinjeksi), build bersih sebelum rilis.

## 7. Model Data (ringkas)

- `User` — id, username/email, password hash, role (`STUDENT` | `ADMIN`), timestamps.
- `Book` — id, judul, penulis, genre, total salinan, timestamps.
- `Loan` — id, `bookId`, `userId`, dipinjam pada, tenggat, dikembalikan pada (nullable),
  denda tercatat (nullable), timestamps. Relasi: banyak `Loan` ke satu `Book` dan satu `User`.

## 8. Kriteria Selesai (Definition of Done)

- [ ] Siswa bisa mendaftar, login, mencari buku, meminjam, dan mengembalikan dari UI.
- [ ] Salinan tersedia selalu konsisten (pinjam mengurangi, kembali menambah, penolakan saat habis).
- [ ] Admin bisa menambah buku/salinan dan melihat daftar pinjaman + overdue.
- [ ] Denda keterlambatan tercatat otomatis saat pengembalian telat.
- [ ] Data antar-pengguna terisolasi di server (dibuktikan dengan test).
- [ ] Test server dan build production hijau; aplikasi live di URL production dengan smoke-test CRUD.
