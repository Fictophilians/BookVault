# BookVault

Aplikasi perpustakaan umum: katalog buku yang bisa dicari, peminjaman per
pengguna dengan tenggat dan denda, serta panel admin untuk katalog dan daftar
overdue. Client mobile ada di `mobile/` (Flutter) dan backend di `server/`
(Express + TypeScript + Prisma + PostgreSQL).

Spesifikasi produk: `docs/PRD.md` (dokumen lokal, tidak di-track Git).

Status: backend live di Vercel preview; aplikasi mobile Flutter sudah terhubung
ke backend tersebut dan mencakup Welcome pra-auth (dengan jelajah katalog tamu),
login/register, katalog, pinjam/kembali, serta panel admin. Tampilan mobile
memakai arah editorial "perpustakaan hangat": header tinta, headline Anton,
kartu katalog bernomor, dan bottom nav Beranda/Pinjaman/Akun sebagai tab
geser dengan state yang dipertahankan. Tab Akun menampilkan profil dengan
email ter-masking (`ad***@domain`) dan foto profil tersinkronisasi ke backend
(`PUT/DELETE /api/auth/avatar`), dengan splash screen berlatar teal utama.
Tamu yang menekan Pinjam/Pinjaman mendapat prompt masuk berupa bottom sheet
tanpa meninggalkan katalog. Katalog tamu menampilkan semua buku sekaligus,
sedangkan anggota login menelusuri katalog per halaman (12 buku, kontrol
nomor halaman `‹ 1 2 3 ›`) lewat `GET /api/books?page=&limit=`.

## Backend

Persyaratan: Node.js 24.

```bash
npm install
npm run dev        # server lokal (:4000)
npm run build      # build server ke dist/
npm run lint       # typecheck server
npm test           # test server
```

Folder `client/` web lama (React/Vite) sudah dipensiunkan; repo ini hanya
berisi `mobile/` dan `server/`.

## Mobile

Persyaratan: Flutter SDK stabil.

Aset visual: logo di `mobile/assets/brand/`; foto hero Welcome/Login/Register
dibundel lokal di `mobile/assets/photos/` (Unsplash License, kredit lengkap di
`mobile/assets/photos/CREDITS.md`, tanpa hotlink saat runtime). Kontrak desain
ada di `design.md` (dokumen lokal, tidak di-track Git).

```bash
cd mobile
flutter pub get
flutter analyze
flutter test
flutter run        # default API base URL sudah mengarah ke backend live
```

Base URL default ada di `mobile/lib/config/api_config.dart`. Bisa dioverride saat
butuh environment lain:

```bash
flutter run --dart-define=API_BASE_URL=https://<domain-backend>
```

Nilai `API_BASE_URL` tidak memakai suffix `/api`; client menambahkan path API
sendiri.

## Deploy Backend (Vercel)

Backend (`server/`) di-deploy sebagai satu fungsi serverless dari root repo:
entrypoint `api/index.mjs` mengekspor app Express hasil build, dan `vercel.json`
mengarahkan semua `/api/*` ke fungsi itu. Project Vercel harus dibuat dengan
**Root Directory = repo root** dan production branch = `main`.

Environment variables yang wajib di-set di dashboard Vercel (Production + Preview,
nilai aslinya jangan pernah di-commit):

| Nama | Isi |
|---|---|
| `DATABASE_URL` | URI **transaction pooler** Supabase (port 6543) + `?pgbouncer=true&connection_limit=1` |
| `DIRECT_URL` | URI **session pooler/direct** (port 5432) — dipakai Prisma saat build/migrasi |
| `JWT_SECRET` | String acak panjang (≥ 32 karakter); server menolak start di production tanpanya |

Catatan:

- Migrasi `20261227131610_add_user_avatar` menambah kolom `avatarUrl` untuk
  endpoint `PUT /api/auth/avatar` dan `DELETE /api/auth/avatar` (validasi
  JPEG/PNG magic byte, batas 300KB, JSON body limit `512kb`). Pastikan backend
  di Vercel sudah ter-deploy ulang supaya endpoint avatar aktif di
  preview/production.
- Migrasi dijalankan dari mesin lokal terhadap database yang sama (`npm run db:deploy -w server` membaca `DIRECT_URL` dari `server/.env`) — tidak perlu migrasi otomatis saat deploy.
- Deployment protection Vercel (SSO) dimatikan untuk project ini karena API-nya
  memang publik — pengamannya JWT di level aplikasi, bukan login Vercel.

Status deploy (25 Des 2026): preview terverifikasi live —
`GET /api/health` membalas `{"ok":true,"db":"up"}` dan `GET /api/books`
mengembalikan 8 buku seed. URL preview yang sedang dipakai mobile:
`https://bookvault-ht1x8xx49-team-adi3.vercel.app`. Production menyusul dari
branch `main` setelah PR `develop → main` di-merge (GitHub repo sudah terhubung
ke project Vercel `bookvault`, production branch = `main`).
