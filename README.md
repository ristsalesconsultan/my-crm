# My CRM

CRM untuk lead, customer, pipeline, jadwal (Google Calendar + email), inbox WhatsApp dengan AI assistant,
dan notifikasi push. Ini replika fungsional dari repo `fsi-crm`, di-rebrand menjadi **My CRM**.

Stack: Next.js 16 (App Router), React 19, TypeScript, Tailwind 4, Supabase, OpenAI, WhatsApp Cloud API, Web Push.

## Setup

1. **Buat project Supabase baru** (jangan pakai project FSI). Jalankan semua file di
   `supabase/migrations/` berurutan (SQL Editor atau `supabase db push`). Mulai dari `20260917000000_baseline.sql`.
2. Salin `.env.example` ke `.env.local`, isi `NEXT_PUBLIC_SUPABASE_URL` dan
   `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` dari project Supabase Anda.
3. Buat user pertama di Supabase Auth, lalu tambahkan baris di tabel `sales_users`
   (kolom `"auth_user-id"` berisi id user Auth, `role` = `Admin`, `status` = `Active`).
4. `pnpm install` lalu `pnpm dev --port 3210`.
5. Opsional, aktifkan satu per satu lewat env (lihat `.env.example` dan folder `docs/`):
   WhatsApp (`docs/whatsapp.md`), OpenAI, Web Push (`docs/notifications.md`),
   Google Calendar dan Resend (`docs/schedules.md`), webhook lead website (`docs/website-leads.md`).

## Perintah

```
pnpm dev        # development
pnpm test       # vitest
pnpm build      # production build
pnpm lint
```

Deploy ke Vercel: set env var yang sama, `vercel.json` sudah disiapkan.
