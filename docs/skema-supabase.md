# Ringkasan skema Supabase (hasil pembacaan per 2026-12-01)

Tabel di schema `public`, semuanya memakai RLS (akses admin lewat `is_admin()`):
`customer_leads`, `credit_simulations`, `test_drive_bookings`, `whatsapp_clicks`,
`lead_notes`, `admin_users`, `site_images`, `vehicle_documents`.

`is_admin()` = pengguna yang `user_id`-nya ada di `admin_users`. Tidak ada konsep role.

## customer_leads (tabel lead utama)
id, full_name, phone_e164, email, first_source, last_seen_at, crm_status,
crm_external_id, created_at, updated_at,
dan (ditambahkan migrasi my_crm_followup_columns) follow_up_at, follow_up_done,
assigned_to (tidak dipakai di CRM personal), vehicle_interest,
dan kolom hasil impor: lead_type, business, location, original_status (sudah ada di database; diverifikasi 2026-12-01).

Aturan data: `phone_e164` wajib format `628` + 8 sampai 11 angka dan unik;
`full_name` 2 sampai 120 karakter; `crm_status` salah satu dari
new, contacted, qualified, won, lost, spam.

## Tabel terkait
- `test_drive_bookings`: customer_id, full_name, whatsapp, vehicle_model, vehicle_variant,
  location_type (showroom/home), preferred_date, preferred_time, notes, status
  (new/contacted/confirmed/completed/cancelled)
- `credit_simulations`: customer_id, vehicle_model, vehicle_variant, otr_price, dp_percent,
  tenor_months, estimated_installment, status (new/contacted/qualified/closed/spam)
- `whatsapp_clicks`: customer_id (opsional), anonymous_id, interaction_type, vehicle_model,
  simulation_id, booking_id, clicked_at
- `lead_notes`: customer_id, note, created_by

## Fungsi yang sudah ada
`import_leads(p_rows jsonb)` (admin, maks 5000 baris; membaca name, phone, email, source;
nomor 08... dinormalkan ke 628..., duplikat digabung), `submit_credit_lead`,
`submit_credit_simulation`, `submit_test_drive`, `track_whatsapp_click`, `is_admin`.

## Riwayat migrasi di Supabase
byd_core_schema, byd_public_rpc, byd_revoke_is_admin_anon, byd_vehicle_documents,
create_vehicle_brochures_bucket, allow_empty_vehicle_documents_and_storage_urls,
crm_notes_and_import_leads, my_crm_followup_columns.
Migrasi sebelum my_crm_followup_columns berasal dari proyek website dan tidak disertakan di sini.
