# BookVault brand assets

Arah visual: **perpustakaan hangat berbasis kertas** — mark "vaulted book"
(dua halaman buku terbuka membentuk arch/vault dengan satu titik kuningan
sebagai keyhole) dan wordmark Fraunces SemiBold.

## Palet

| Token | Hex | Pemakaian |
|---|---|---|
| paper | `#FAF6EF` | latar splash & kanvas |
| teal | `#0F766E` | mark utama, app icon background |
| brass | `#B45309` | titik keyhole di atas paper |
| brass terang | `#F0B45A` | titik keyhole di atas teal |
| ink | `#1C1917` | wordmark & versi monokrom |

## File

- `bookvault-mark.svg` / `bookvault-mark-1024.png` — mark utama teal + brass, transparan.
- `bookvault-mark-paper.svg` / `bookvault-mark-paper-1024.png` — mark paper + brass terang untuk latar teal.
- `bookvault-mark-ink.svg` / `bookvault-mark-ink-1024.png` — versi monokrom (stamp/cetak).
- `bookvault-logo.svg` / `bookvault-logo-1600.png` — lockup horizontal mark + wordmark.
- `../../design/brand-preview.png` — review sheet semua varian dan ukuran kecil.

SVG adalah master vektor; PNG adalah hasil export transparan untuk runtime dan
native Android. Garis halaman memakai cutout transparan, jadi tetap bersih di
background terang maupun gelap.

## Pemakaian di aplikasi

- Flutter: widget `lib/widgets/brand_mark.dart` (`primary`, `onTeal`, `ink`);
  aset PNG terdaftar di `pubspec.yaml`.
- Android: adaptive icon (`mipmap-anydpi-v26/ic_launcher.xml` + foreground paper
  di tiap density, background `@color/ic_launcher_background`), legacy icon
  rounded-square teal, dan splash teal + mark paper di
  `drawable-*/splash_mark.png` / `drawable*/launch_background.xml` (termasuk
  `values-v31`/`values-night-v31` untuk Android 12+, dengan ikon status bar
  terang di atas latar teal).
- Foto hero layar Welcome/Login/Register ada di `../photos/` - lihat
  `../photos/CREDITS.md` untuk fotografer dan lisensi Unsplash.

## Regenerasi

Edit SVG master lalu export ulang PNG dengan canvas transparan (1024×1024 untuk
mark, 1600 px lebar untuk logo lockup). Jangan edit PNG langsung supaya semua
varian tetap berasal dari master yang sama.
