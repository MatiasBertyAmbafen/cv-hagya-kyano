# Website Resmi CV HAGYA KYANO

**Kontraktor & Leveransir** — Pekerjaan Konstruksi · Kualifikasi Kecil · Subklasifikasi BG006 (Konstruksi Gedung Pendidikan) · KBLI 41016

Alamat: Jalan Misool, Kota Waisai, Kabupaten Raja Ampat
Direktur/PJBU: Fransiskus Bernadus Mambrasar · Telepon: 081354107296 · Email: gafur0831@gmail.com

---

## Ringkasan

Satu aplikasi web mandiri (**`index.html`**) berisi:

1. **Website publik** 13 navigasi: Beranda, Profil, Tentang Kami, Visi & Misi, Legalitas, Bidang Usaha, Pengalaman Pekerjaan (tabel + filter + detail + cetak portofolio PDF), Galeri Proyek, Dokumentasi Pekerjaan, Berita & Informasi, Kontak, Login Administrator, Dashboard Admin.
2. **Dashboard administrator penuh**: manajemen proyek, pengalaman pekerjaan (dengan **impor dari Word/CSV**), keuangan proyek (anggaran/pemasukan/pengeluaran + rekap + cetak/export), arsip dokumen per proyek & dokumen perusahaan (privat), laporan & cetak berkop surat, berita, galeri, pesan, **pengaturan konten/tampilan penuh** (teks, warna, huruf, background, logo, menu, halaman kustom, SEO, modul), pengguna & hak akses, log aktivitas, **tempat sampah (recycle bin)**, backup & pemulihan, dan integrasi **Supabase**.

## Teknologi

| Lapisan | Teknologi |
|---|---|
| Frontend | HTML/CSS/JavaScript murni (vanilla) — tanpa framework, tanpa build step |
| Penyimpanan lokal | localStorage (data terstruktur) + IndexedDB (berkas dokumen privat) |
| Autentikasi lokal | PBKDF2-SHA256 150.000 iterasi + 2FA TOTP (RFC 6238) |
| Backend cloud (opsional) | **Supabase** — PostgreSQL, Auth, Storage privat (bucket `arsip-perusahaan`), RLS |
| Server statis (opsional) | `server.js` — Node.js ≥ 18, tanpa dependensi eksternal |

## Menjalankan Secara Lokal

**Cara tercepat:** buka `index.html` langsung di peramban (klik dua kali).

**Dengan server Node:**

```bash
npm install        # tanpa dependensi, hanya membuat lockfile
npm start          # node server.js → http://localhost:3000
```

**Login awal:** `admin` / `AdminHK@2026` — sistem **mewajibkan ganti password** saat login pertama.

## Struktur Folder

```
├── index.html              # Aplikasi lengkap (frontend + logika manajemen)
├── server.js               # Server statis Node.js (opsional, untuk Hostinger Node)
├── package.json            # Metadata + script start
├── package-lock.json       # Lockfile
├── .env.example            # Contoh environment (tanpa rahasia)
├── DATABASE_SUPABASE.sql   # Skema lengkap: tabel, RLS, bucket privat, indeks
├── supabase/
│   ├── schema.sql          # (salinan skema tabel + RLS)
│   └── storage.sql         # (bucket + kebijakan storage)
├── docs/
│   ├── BACKUP_PEMULIHAN.md
│   ├── PANDUAN_PENGELOLAAN.md
│   └── PENGUJIAN.md
├── public/
│   └── logo/logo.svg       # Logo HK (SVG vektor)
├── PANDUAN_INSTALASI.pdf
└── PANDUAN_HOSTING.pdf
```

## Konfigurasi Supabase (Ringkas)

1. Buat proyek di [supabase.com](https://supabase.com).
2. Dashboard → **SQL Editor** → tempel seluruh isi `DATABASE_SUPABASE.sql` → Run.
3. Authentication → Users → buat pengguna admin (email + password).
4. Jadikan Super Admin: jalankan blok SEED di akhir file SQL (ganti email).
5. Dashboard Admin website → **Supabase** → isi Project URL + **anon key** → Uji Koneksi → aktifkan.
6. Sinkronisasi: **Tarik** (remote → lokal) / **Dorong** (lokal → remote). Dokumen terunggah ke bucket privat `arsip-perusahaan` dan diunduh lewat **signed URL** berbatas waktu.

Detail lengkap: `PANDUAN_INSTALASI.pdf` · Deployment: `PANDUAN_HOSTING.pdf`.

## Keamanan — Ringkas

- Password di-hash PBKDF2-SHA256 (150.000 iterasi, salt unik) — **tidak pernah plaintext**.
- Rate-limit login (kunci akun otomatis), sesi idle 30 menit, riwayat login & log aktivitas.
- Seluruh konten di-escape (anti-XSS); tanpa SQL langsung (anti SQL-injection); aksi destruktif wajib konfirmasi; hapus → tempat sampah (dapat dipulihkan).
- Dokumen privat di IndexedDB / Supabase Storage privat (RLS + signed URL) — **tidak dapat diakses publik**.
- Service_role key **tidak pernah** dipakai di frontend. Anon key publik aman karena dilindungi RLS.
- HTTPS dipaksakan otomatis saat dipasang di domain; header keamanan diset server.js.

## Catatan

- Data lokal tersimpan **per perangkat/peramban** — gunakan menu Backup untuk memindahkan/mengarsipkan data.
- Foto visual pada galeri bawaan adalah **visual referensi**; ganti dengan dokumentasi asli perusahaan melalui Galeri/Pustaka Media.
- Data 16 pengalaman pekerjaan diimpor dari dokumen resmi "Daftar Pengalaman Pekerjaan" via Dashboard → Pengalaman Pekerjaan → **Impor dari Word/CSV** (blok tabel di Word → salin → tempel).
