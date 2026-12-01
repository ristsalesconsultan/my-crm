# Migrasi yang DIUSULKAN (belum diterapkan)

File di folder ini sengaja TIDAK berada di `supabase/migrations/` supaya tidak ikut
terjalankan oleh `supabase db push`. Pindahkan ke `migrations/` (dengan nomor versi
yang sesuai) hanya setelah direview dan disetujui.

- `20261201_notifikasi_personal_DRAFT.sql`: sistem notifikasi internal (tabel
  `crm_notifications`, `crm_appointments`, trigger, pengingat, realtime).
