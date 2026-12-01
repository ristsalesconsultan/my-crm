# My CRM

CRM personal (satu pengguna) untuk mengelola lead dari website BYD Bali.

## Isi repo
| Path | Keterangan |
|---|---|
| `index.html` | Prototipe UI lengkap dalam satu file: login, Dashboard, Leads, Pipeline, Kalender, Statistik, Follow-up, Bantuan, Pengaturan (tema, bahasa ID/EN) |
| `assets/` | Logo My CRM (PNG transparan) dan logo asli |
| `template-leads.csv` | Baris judul kolom untuk impor CSV (tanpa data) |
| `supabase/migrations/` | Migrasi yang **sudah diterapkan** ke Supabase |
| `supabase/proposed/` | Draf migrasi notifikasi, **belum diterapkan** (perlu review) |
| `docs/` | Ringkasan skema Supabase dan desain notifikasi |
| `CLAUDE.md` | Aturan proyek untuk Claude Code |
| `vercel.json`, `.gitignore`, `.env.example` | Konfigurasi |

## Menjalankan prototipe
Buka `index.html` di browser. Login dengan email valid dan kata sandi minimal 6 karakter
(Supabase Auth).

Setelah login dengan akun yang terdaftar di `admin_users`, data dimuat dari tabel `customer_leads` dan
`lead_notes` di Supabase. Tambah/edit/hapus lead, status, follow-up, dan catatan otomatis disinkronkan.
Jika ada baris yang ditolak database (email salah format, telepon kembar, dst.), muncul pesan yang
menyebut nama lead dan alasannya; baris lain tetap tersimpan.

## Deploy ke Vercel
Impor repo ini di vercel.com/new. Tidak perlu build; Vercel menyajikan `index.html`.

## Upload ke GitHub
GitHub tidak mengekstrak zip secara otomatis.
1. Ekstrak `my-crm.zip` di komputer.
2. Lewat web: buka repo, **Add file > Upload files**, seret isi folder `my-crm` (bukan file zip), lalu Commit.
3. Atau lewat terminal:
   ```
   cd my-crm
   git init && git add . && git commit -m "My CRM prototipe"
   git branch -M main
   git remote add origin https://github.com/<akun>/<repo>.git
   git push -u origin main
   ```
Jika repo `mycrm` sudah berisi proyek Next.js, unggah ke repo/branch baru atau ke subfolder
agar `README.md`, `.gitignore`, dan `vercel.json` yang ada tidak tertimpa.

Pastikan tidak ada file data pelanggan (CSV) ikut ter-commit; `.gitignore` sudah memblokirnya.

## Langkah berikutnya
1. Review dan setujui `supabase/proposed/` sebelum diterapkan.
2. Bangun versi Next.js + Supabase Auth yang membaca `customer_leads`, menggantikan prototipe.
3. UI notifikasi (lonceng, panel, realtime, browser notification) setelah tabelnya disetujui.
