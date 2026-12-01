# Desain Notifikasi My CRM (Personal, Satu Pengguna)

Status: **draf untuk review. Belum ada perubahan di Supabase.**
SQL lengkap: `notifikasi-crm-personal-DRAFT.sql`.

## Yang dihapus dari rancangan sebelumnya
- Role admin/manager/sales (`crm_user_roles`, `crm_role()`)
- Aturan penerima dan mute (`crm_notification_types`, `crm_notification_rules`, `crm_notification_prefs`)
- Fan-out ke banyak penerima, kolom `user_id`, `severity`, `payload`
- Kolom `assigned_user_id`
- Fungsi `crm_mark_read`, `crm_mark_all_read`, `crm_purge_old_notifications` (diganti UPDATE langsung)

## Yang diusulkan (hanya 2 tabel baru)
| Objek | Fungsi |
|---|---|
| `crm_appointments` | Janji temu pribadi: judul, waktu mulai/selesai, lead terkait (opsional), lokasi, catatan, warna, status, menit pengingat. Tampil di Kalender. |
| `crm_notifications` | Notifikasi: tipe, judul, isi, entitas terkait, `read_at`, `dedupe_key`. |
| `crm_push()` | Fungsi internal pembuat notifikasi (tidak bisa dipanggil dari klien). |
| 4 trigger AFTER INSERT | Lead baru, test drive, simulasi kredit, klik WhatsApp (hanya kejadian dari website). |
| `crm_sync_reminders()` | Follow-up hari ini, follow-up terlambat, dan pengingat appointment. Dipanggil CRM saat dibuka dan tiap 5 menit. |
| `trg_followup_resolve` | Follow-up selesai atau dijadwal ulang: notifikasinya otomatis ditandai dibaca. |
| Realtime | Hanya tabel `crm_notifications`. |

Tidak diubah: tabel, kolom, fungsi, trigger, dan policy yang sudah ada, termasuk `admin_users` dan `is_admin()`.

## Tipe notifikasi
`lead_new`, `test_drive_new`, `credit_simulation_new`, `followup_due`, `followup_overdue`, `whatsapp_click`, `appointment_reminder`.

## Keamanan (RLS)
- Hanya akun yang ada di `admin_users` (login Anda) yang bisa membaca, menandai dibaca, dan menghapus notifikasi, serta mengelola appointment. Memakai `is_admin()` yang sudah ada.
- Dari klien hanya kolom `read_at` yang bisa diubah. Tidak ada INSERT dari klien.
- `anon` tidak punya akses ke kedua tabel dan fungsi internal.
- Semua trigger memakai exception handler: jika notifikasi gagal, form website tetap tersimpan.
- Nomor telepon dan email tidak disalin ke tabel notifikasi.

## Perilaku
- Notifikasi website dibuat hanya jika pembuatnya bukan Anda yang sedang login. Impor dan tambah manual tidak memicu notifikasi.
- Klik WhatsApp anonim yang tidak bisa dilacak ke lead tidak membuat notifikasi; maksimal 1 per lead per jam.
- Appointment: pengingat dibuat saat waktu mulai masuk jendela `remind_before_minutes` (bawaan 60 menit). Ketepatan mengikuti interval pengecekan 5 menit selama CRM terbuka.
- Zona waktu: Asia/Makassar (WITA).

## UI (dibuat setelah database disetujui)
Lonceng + badge, panel (popover desktop, sheet penuh di HP), tab Semua / Belum dibaca, filter tipe, grup Hari ini / Kemarin / Lebih lama, klik item = tandai dibaca lalu buka lead/booking/appointment, tombol Mark All as Read, toast realtime, notifikasi browser (izin lewat tombol; preferensi disimpan di perangkat). Di iPhone, notifikasi browser hanya bekerja jika CRM ditambahkan ke Layar Utama.

## Pengujian setelah migrasi
Pemeriksaan skema, RLS, dan advisor keamanan; uji realtime dua sesi; uji lewat satu data uji sementara yang langsung dihapus (hanya dengan izin Anda).
