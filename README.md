# BookVault

Aplikasi web full-stack untuk pencatatan peminjaman buku perpustakaan sekolah:
katalog yang bisa dicari, peminjaman per pengguna dengan tenggat dan denda,
serta panel admin untuk katalog dan daftar overdue.

Spesifikasi produk: [docs/PRD.md](docs/PRD.md)

Status: fondasi awal — scaffold client/server dan health check selesai.

## Menjalankan

Persyaratan: Node.js 24.

```bash
npm install
npm run dev        # client (:5173) + server (:4000) sekaligus
npm run build      # build server lalu client
```

Client mem-proxy `/api` ke server lokal, jadi health check tampil di halaman utama.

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

- Migrasi dijalankan dari mesin lokal terhadap database yang sama (`npm run db:deploy -w server` membaca `DIRECT_URL` dari `server/.env`) — tidak perlu migrasi otomatis saat deploy.
- Aplikasi mobile diarahkan ke backend ini lewat `--dart-define=API_BASE_URL=https://<domain-vercel>` (tanpa suffix `/api`).
