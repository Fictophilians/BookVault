# BookVault Mobile (Flutter)

Klien mobile BookVault untuk perpustakaan umum: katalog yang bisa dicari
tamu maupun pengguna login, peminjaman 7 hari dengan maksimal 3 pinjaman aktif
dan denda Rp1.000 per hari telat, serta panel admin untuk katalog dan pinjaman
bermasalah. Pengguna login dapat mengganti foto profil (tersimpan lokal di
perangkat) dari tab Akun, dan keluar selalu lewat dialog konfirmasi.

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
- `lib/widgets/` - `BookCard` (cover portrait 2:3), `AvatarCircle`,
  `SectionLabel`, `VaultPageHeader`, `StatePanel`, `BrandMark`,
  `AvailabilityBadge`.
- `lib/services/` - `ApiClient` (HTTP + JWT Bearer), `TokenStorage`
  (token, role, nama, email, path foto profil di secure storage; email hanya
  ditampilkan ter-masking di tab Profil), dan `AvatarService` (pilih foto
  dari galeri/kamera sebagai foto profil lokal perangkat).
- `lib/theme.dart` - token warna, tipografi Anton/Fraunces/Inter/JetBrains
  Mono, radius, dan tema komponen.

## Aset visual

- `assets/brand/` - logo dan mark BookVault (lihat `assets/brand/README.md`).
- `assets/photos/` - foto hero Welcome/Login/Register, dibundel lokal dengan
  Unsplash License; kredit di `assets/photos/CREDITS.md`.

## Catatan rilis

Hanya build debug yang sudah diverifikasi di perangkat fisik. Rilis production
(`main`) masih ditahan; backend preview dipakai untuk pengujian mobile.
