# BookVault Mobile (Flutter)

Klien mobile BookVault untuk perpustakaan umum: katalog yang bisa dicari
tamu maupun pengguna login, peminjaman 7 hari dengan maksimal 3 pinjaman aktif
dan denda Rp1.000 per hari telat, serta panel admin untuk katalog (termasuk
tambah buku dan ubah jumlah stok salinan via `PATCH /api/admin/books/:id`) dan
pinjaman bermasalah. Mengetuk kartu buku membuka bottom sheet detail buku sebelum
meminjam. Buku yang sedang dipinjam otomatis ditandai `Dipinjam` di katalog
dan membuka pintasan `Lihat di Pinjaman` di detail buku (dengan aksi `Salin info`).
Katalog mendukung skeleton loading pulse, pull-to-refresh, serta fitur **Disimpan**
(bookmark lokal per akun via `BookmarkStorage` dan `SavedBooksSheet`). Pinjaman
aktif yang belum telat dapat diperpanjang 1× (+7 hari) lewat
`POST /api/loans/:id/renew`, dilengkapi filter status, pencarian lokal, dan badge
jumlah pinjaman aktif di bottom nav. Panel admin memakai `NestedScrollView` dengan strip
statistik horizontal (`AdminStatsBanner` via `GET /api/admin/stats`), tab Buku
yang lega (`AdminBookTile`, `AddBookSheet`, `EditBookSheet`, hapus buku aman via
`DELETE /api/admin/books/:id`, pencarian & pull-to-refresh), serta tab Pinjaman
(`AdminLoanTile`, pencarian lokal, strip filter horizontal). Pengguna login dapat
mengganti nama tampilan (`PATCH /api/auth/me`), password (`PUT /api/auth/password`),
serta mengganti atau menghapus foto profil dari tab Akun (aksen garis teal utama;
pill `ADMIN` emas, pill `ANGGOTA`/`TAMU` teal terang `primaryBright`); foto disinkronkan ke backend (`PUT/DELETE /api/auth/avatar`), dicache
lokal di perangkat, dipulihkan saat login, dan dihapus server-first. Keluar
selalu lewat dialog konfirmasi.

## Menjalankan

Persyaratan: Flutter SDK stabil.

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Base URL default ada di `lib/config/api_config.dart` dan sudah mengarah ke
backend live. Override bila perlu:

```bash
flutter run --dart-define=API_BASE_URL=https://<domain-backend>
```

Nilai `API_BASE_URL` tidak memakai suffix `/api`.

## Struktur singkat

- `lib/main.dart` - shell aplikasi: sesi tersimpan, Welcome pra-auth, alur
  tamu, navigasi Login/Pinjaman/Admin.
- `lib/pages/` - Welcome, Login/Register, shell tab Beranda/Pinjaman/Akun
  (tab bergeser, state dipertahankan; tamu menekan Pinjam/Pinjaman mendapat
  guest prompt sheet), Panel Admin.
- `lib/widgets/` - `BookCard` (cover portrait 2:3), `BookCover`,
  `CatalogSkeletonCard`, `BookDetailSheet`, `SavedBooksSheet`, `AddBookSheet`,
  `EditBookSheet`, `EditBookCopiesDialog`, `AdminBookTile`, `AdminLoanTile`,
  `EditNameDialog`, `ChangePasswordDialog`, `AdminStatsBanner`, `CatalogPager`,
  `AvatarActionSheet`, `GuestPromptSheet`, `HomeHeader`, `AvatarCircle`,
  `CatalogFilterBar`, `CatalogFilterSheet`, `SectionLabel`, `VaultPageHeader`,
  `StatePanel`, `BrandMark`, `AvailabilityBadge`.
- `lib/models/` - `Book`, `PagedBooks`, `BookFilter` (`BookSort`), `Loan`,
  `AppUser`, `AdminStats`.
- `lib/services/` - `ApiClient` (HTTP + JWT Bearer, termasuk sinkronisasi foto
  profil), `TokenStorage` (token, role, nama, email, path foto profil di secure
  storage; email hanya ditampilkan ter-masking di tab Profil), `BookmarkStorage`
  (bookmark buku lokal per akun di secure storage), dan
  `AvatarService` (pilih foto dari galeri/kamera, cache lokal di perangkat,
  encode/restore data URL dari backend).
- `lib/theme.dart` - token warna, tipografi Anton/Fraunces/Inter/JetBrains
  Mono, radius, dan tema komponen.

## Aset visual

- `assets/brand/` - logo dan mark BookVault (lihat `assets/brand/README.md`).
- `assets/photos/` - foto hero Welcome/Login/Register, dibundel lokal dengan
  Unsplash License; kredit di `assets/photos/CREDITS.md`.

## Catatan rilis

Build release APK v0.2.0+1 mengarah ke backend production stabil
`https://bookvault-zeta-ten.vercel.app` (di-deploy dari `main`, PR #18).
Release APK masih memakai debug signing key untuk pengujian/demo portfolio
(bukan distribusi Play Store).
