# Design — BookVault

Pedoman visual dan interaksi BookVault. Dokumen ini adalah kontrak: perubahan token atau
pola komponen harus tertulis di sini dulu, baru diterapkan ke kode. Produk didefinisikan di
[docs/PRD.md](docs/PRD.md); dokumen ini hanya mengatur bagaimana produk itu tampak dan bergerak.

## 1. Tugas tiap layar

| Layar | Pekerjaan pengguna | Aksi utama |
|---|---|---|
| Katalog (beranda) | Menemukan buku yang dikenal secepat mungkin | Cari judul/penulis, lihat ketersediaan |
| Detail buku | Memutuskan jadi meminjam atau tidak | Pinjam buku |
| Pinjaman Saya | Mengembalikan buku sebelum tenggat | Kembalikan, lihat denda |
| Panel Admin | Mengelola katalog dan pinjaman bermasalah | Tambah buku, tandai kembali, selesaikan overdue |

## 2. Arah visual

**Perpustakaan hangat berbasis kertas.** Berbeda dari bahasa "API console" di portfolio
pemiliknya, BookVault sengaja terasa seperti rak buku sungguhan: kertas hangat, tinta pekat,
aksen hijau rak perpustakaan, dan aksen kuningan untuk peringatan. Judul buku ditampilkan
dengan serif khas rak buku; data mesin (nomor rak, tanggal, kode) dengan mono.

Komposisi 60-40-10: 60% kanvas kertas, 30% permukaan kartu/border/chip, 10% aksen pekat
(hijau rak untuk aksi utama, kuningan hanya untuk yang mendesak).

Cover buku awal adalah **blok tipografi** (warna per genre + judul serif + inisial penulis),
bukan gambar eksternal — tidak ada masalah hak cipta dan tetap terbaca sebagai buku.

## 3. Tokens (`client/src/index.css` — Tailwind v4 `@theme`)

| Token | Nilai | Peran |
|---|---|---|
| `--color-bg-base` | `#FAF6EF` | Latar halaman (kertas) |
| `--color-surface-card` | `#FFFDF8` | Kartu & panel |
| `--color-surface-border` | `#E7DFD3` | Garis dan border |
| `--color-text-main` | `#1C1917` | Teks utama |
| `--color-text-muted` | `#6E675D` | Teks sekunder |
| `--color-primary` | `#0F766E` | Aksi utama (pinjam, fokus) |
| `--color-primary-contrast` | `#FFFFFF` | Teks di atas primary |
| `--color-accent-soft` | `#E9EFEA` | Hover & chip netral |
| `--color-success` | `#15803D` | Tersedia |
| `--color-warning` | `#B45309` | Mendekati tenggat / denda |
| `--color-danger` | `#B3261E` | Telat / ditolak |

Tipografi:

- Display (judul halaman & judul buku): **Fraunces**, 600–700.
- UI/body: **Inter**, 400–600.
- Label mesin (nomor rak, tanggal, kode loan): **JetBrains Mono**, uppercase, tracking 0.08em.

Radius: kartu 10px, kontrol 8px, badge status pill. Pemisah adalah border 1px, bukan shadow;
shadow hanya untuk dialog yang benar-benar mengambang.

## 4. Layout

- Kontainer maks 1120px, padding horizontal 16px (mobile) / 24px (desktop).
- Di bawah 640px katalog adalah **daftar baris**: cover blok 48px di kiri, judul+penulis,
  chip genre, dan badge ketersediaan — bisa dipindai dalam satu jempol.
- Dari 768px katalog menjadi grid 2 kolom, dari 1024px menjadi 3 kolom kartu.
- Breakpoint uji: 320 / 375 / 768 / 1024 / 1440.

## 5. Komponen kunci

- **SearchBar** — tinggi 44px, ikon cari, placeholder "Cari judul atau penulis…", shortcut `/` memfokuskan field ini.
- **AvailabilityBadge** — selalu teks + titik status, tidak pernah warna saja:
  `Tersedia · 2 salinan` (hijau), `Habis · sedang dipinjam` (kuningan), `Telat` pada loan (merah).
- **BookCard / BookRow** — cover blok tipografi, judul serif, penulis, genre, badge ketersediaan.
- **LoanRow** — judul buku, tanggal tenggat mono, hitung mundur dalam kata ("3 hari lagi",
  "Telat 2 hari"), denda tercatat bila ada.
- **Tombol Pinjam** — primary; nonaktif menampilkan alasan ("Semua salinan sedang dipinjam"),
  bukan tombol mati tanpa keterangan.
- **EmptyState** — untuk pencarian tanpa hasil dan daftar pinjaman kosong, dengan satu kalimat
  penjelasan dan satu aksi (reset pencarian / jelajahi katalog).
- **Dialog konfirmasi** — memakai `<dialog>` native (fokus, Esc, backdrop gratis), pola yang sama
  seperti aplikasi lain milik pemiliknya.

## 6. Gerak

- Masuk kartu/section: fade + naik 12px, 200–250ms, sekali per elemen saat masuk viewport.
- Hover: border menguat, cover naik 2px; tanpa parallax, tanpa animasi dekoratif berulang.
- Dialog: fade + scale 0.98→1 mengikuti pola native.
- `prefers-reduced-motion` mematikan semua gerakan (durasi ~0, state akhir selalu terlihat).

## 7. Aksesibilitas

- Kontras teks ≥ 4.5:1 (teks sekunder di atas kertas adalah batas bawahnya).
- Focus ring: outline 2px `--color-primary` offset 2px, tidak pernah dihapus tanpa pengganti.
- Status (tersedia/habis/telat) tidak pernah dibedakan warna saja — selalu ada label teks.
- Target sentuh ≥ 44px untuk semua kontrol katalog dan pinjaman.
- Judul cover blok tipografi bersifat dekoratif (`aria-hidden`); judul buku adalah teks aslinya.

## 8. Pola yang ditolak (sengaja)

- Gradien ungu/biru generik dan hero bergaya SaaS — terlalu jauh dari rasa perpustakaan.
- Rating bintang, review, dan rekomendasi sosial — di luar PRD.
- Filter facet kompleks ala OPAC besar — MVP cukup pencarian + chip ketersediaan.
- Scanner barcode dan virtual shelf browsing — kandidat fase 2, bukan sekarang.

## Appendix A — Riset referensi (diakses 20 Des 2026)

| Referensi | Yang diambil | Yang ditolak / tidak dipakai |
|---|---|---|
| **Libib** — Library page & Items docs (support.libib.com) | Search-first di atas katalog; hitungan item unik + total salinan; detail item memuat metadata dan bagian *Copies* per salinan — diadaptasi menjadi badge ketersediaan + jumlah salinan | Barcode scanner, rating, multi-koleksi media (film/game) |
| **VuFind (KU OPAC)** — halaman sistem katalog Universitas Eichstätt (ku.de) | Ketersediaan yang terbaca sekilas di hasil pencarian; layout yang dioptimalkan untuk smartphone | Smart Search bahasa alami dan favorites list (kompleksitas di luar MVP) |
| **University of Toronto Libraries** — studi katalog responsif (Code4Lib Journal #23, journal.code4lib.org/articles/9195) | Hasil pencarian dengan facet & opsi sortir; halaman detail dengan menu lengket ke bagian konten | Browse call-number/subject authority ala riset lanjutan |
| **Wise OPAC** — dokumentasi pencarian OPAC (help.wise.oclc.org) | Taksonomi status eksplisit: *Available / Loaned / Not available* sebagai inspirasi label status BookVault; facet dengan hitungan hasil | Integrasi sumber eksternal (e-book, audiobook) |

Prinsip umum dari semua referensi: katalog yang baik membuat status ketersediaan terbaca
dalam <1 detik dan pencarian terasa seperti mesin pencari, bukan formulir kaku.
