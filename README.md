# PerpustakaanMini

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
