# My CRM: aturan proyek untuk Claude Code

- CRM **personal, satu pengguna**. Tidak ada role sales/manager, tidak ada pembagian lead
  antar-user. Login Supabase Auth tetap dipakai untuk keamanan; akses data lewat `is_admin()`.
- **Tanpa data mock atau sampel.** Data berasal dari leads_rows.csv / database Supabase milik pemilik.
- **Tanpa migrasi destruktif tanpa persetujuan.** Tampilkan SQL dulu untuk direview; hanya
  menambah (additive) kecuali disetujui. Jangan mengubah tabel/fungsi website yang sudah ada.
- Stack tujuan: Next.js, React, TypeScript, Tailwind CSS, Lucide React, Recharts, Zod,
  Supabase (PostgreSQL, Auth, RLS, Storage), deploy di Vercel.
- Bahasa UI: Indonesia dan English (pengaturan bahasa).
- Skema nyata ada di `docs/skema-supabase.md`. Tabel lead utama: `customer_leads`.
- `index.html` adalah prototipe UI (data di localStorage, login masih tampilan). Versi
  produksi dibuat di Next.js dan menggantikannya.
- Draf migrasi notifikasi ada di `supabase/proposed/` (belum disetujui/diterapkan).
