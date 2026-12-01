-- Sudah DITERAPKAN ke proyek Supabase (versi 20261201043235, my_crm_followup_columns).
-- Hanya menambah kolom dan indeks; kolom lama tidak diubah.
alter table public.customer_leads
  add column if not exists follow_up_at timestamptz,
  add column if not exists follow_up_done boolean not null default false,
  add column if not exists assigned_to text,
  add column if not exists vehicle_interest text;

create index if not exists customer_leads_crm_status_idx
  on public.customer_leads (crm_status);

create index if not exists customer_leads_follow_up_idx
  on public.customer_leads (follow_up_at)
  where follow_up_done = false and follow_up_at is not null;
