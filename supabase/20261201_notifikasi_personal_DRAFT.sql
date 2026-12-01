-- =====================================================================
-- DRAFT UNTUK REVIEW (versi PERSONAL, satu pengguna). BELUM DIJALANKAN.
-- Notifikasi internal My CRM tahap 1: dalam aplikasi + realtime.
--
-- Prinsip:
--  * Hanya MENAMBAH 2 tabel baru + fungsi/trigger. Tidak mengubah atau
--    menghapus tabel, kolom, fungsi, trigger, atau policy yang sudah ada.
--  * Akses memakai is_admin() yang sudah ada (anggota admin_users = Anda).
--    Tidak ada role, user_id penerima, atau penugasan lead.
--  * Error di sistem notifikasi tidak boleh menggagalkan form website.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1) Appointment (janji temu pribadi; tampil di Kalender dan jadi pengingat)
-- ---------------------------------------------------------------------
create table if not exists public.crm_appointments (
  id                    uuid primary key default gen_random_uuid(),
  title                 text not null check (char_length(title) between 1 and 200),
  starts_at             timestamptz not null,
  ends_at               timestamptz,
  customer_id           uuid references public.customer_leads(id) on delete set null,
  location              text check (location is null or char_length(location) <= 200),
  notes                 text check (notes is null or char_length(notes) <= 2000),
  color                 text not null default 'p' check (color in ('p','g','o','b')),
  status                text not null default 'scheduled'
                        check (status in ('scheduled','done','cancelled')),
  remind_before_minutes int  not null default 60
                        check (remind_before_minutes between 0 and 1440),
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now(),
  check (ends_at is null or ends_at >= starts_at)
);

create index if not exists crm_appointments_starts_idx
  on public.crm_appointments (starts_at) where status = 'scheduled';

create index if not exists crm_appointments_customer_idx
  on public.crm_appointments (customer_id);

-- memakai fungsi updated_at yang sudah ada di proyek
create or replace trigger trg_crm_appointments_updated
  before update on public.crm_appointments
  for each row execute function public.set_updated_at();

alter table public.crm_appointments enable row level security;

create policy "admin manages crm_appointments" on public.crm_appointments
  for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

revoke all on public.crm_appointments from anon;
grant select, insert, update, delete on public.crm_appointments to authenticated;

-- ---------------------------------------------------------------------
-- 2) Tabel notifikasi (satu baris per kejadian, untuk akun Anda)
-- ---------------------------------------------------------------------
create table if not exists public.crm_notifications (
  id          uuid primary key default gen_random_uuid(),
  type        text not null check (type in (
                'lead_new','test_drive_new','credit_simulation_new',
                'followup_due','followup_overdue','whatsapp_click',
                'appointment_reminder')),
  title       text not null,
  body        text,
  entity_type text check (entity_type in (
                'lead','test_drive','credit_simulation','whatsapp_click','appointment')),
  entity_id   uuid,
  customer_id uuid references public.customer_leads(id) on delete cascade,
  dedupe_key  text,
  read_at     timestamptz,
  created_at  timestamptz not null default now()
);

-- mencegah notifikasi ganda untuk kejadian yang sama
create unique index if not exists crm_notifications_dedupe_uq
  on public.crm_notifications (dedupe_key) where dedupe_key is not null;

create index if not exists crm_notifications_created_idx
  on public.crm_notifications (created_at desc);

create index if not exists crm_notifications_unread_idx
  on public.crm_notifications (created_at desc) where read_at is null;

create index if not exists crm_notifications_customer_idx
  on public.crm_notifications (customer_id);

alter table public.crm_notifications enable row level security;

-- Hanya akun admin (Anda) yang bisa melihat, menandai dibaca, dan menghapus.
-- Tidak ada policy INSERT: notifikasi hanya dibuat oleh fungsi/trigger internal.
create policy "admin reads crm_notifications" on public.crm_notifications
  for select to authenticated using (public.is_admin());

create policy "admin marks crm_notifications read" on public.crm_notifications
  for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

create policy "admin deletes crm_notifications" on public.crm_notifications
  for delete to authenticated using (public.is_admin());

revoke all on public.crm_notifications from anon, authenticated;
grant select, delete on public.crm_notifications to authenticated;
grant update (read_at) on public.crm_notifications to authenticated;  -- hanya kolom read_at

-- ---------------------------------------------------------------------
-- 3) Fungsi internal pembuat notifikasi (tidak bisa dipanggil dari klien)
-- ---------------------------------------------------------------------
create or replace function public.crm_push(
  p_type        text,
  p_title       text,
  p_body        text,
  p_entity_type text,
  p_entity_id   uuid,
  p_customer_id uuid,
  p_dedupe      text default null
) returns int
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare v_n int;
begin
  insert into public.crm_notifications
    (type, title, body, entity_type, entity_id, customer_id, dedupe_key)
  values
    (p_type, p_title, p_body, p_entity_type, p_entity_id, p_customer_id, p_dedupe)
  on conflict (dedupe_key) where dedupe_key is not null do nothing;
  get diagnostics v_n = row_count;
  return v_n;
end $$;

revoke all on function public.crm_push(text,text,text,text,uuid,uuid,text)
  from public, anon, authenticated;

-- ---------------------------------------------------------------------
-- 4) Trigger kejadian dari website
--    Aktif hanya bila pembuatnya BUKAN Anda yang sedang login
--    (auth.uid() kosong = pengunjung website). Impor/tambah manual saat
--    login tidak memicu notifikasi. Untuk impor massal lewat SQL:
--       set local crm.skip_notifications = 'on';
-- ---------------------------------------------------------------------
create or replace function public.trg_notify_lead_new()
returns trigger language plpgsql security definer
set search_path = public, pg_temp
as $$
begin
  if auth.uid() is null
     and coalesce(current_setting('crm.skip_notifications', true), '') <> 'on' then
    begin
      perform public.crm_push('lead_new', 'Lead baru dari website',
        NEW.full_name || coalesce(' · ' || NEW.first_source, ''),
        'lead', NEW.id, NEW.id, 'lead_new:' || NEW.id);
    exception when others then
      raise warning 'crm notify (lead_new) gagal: %', sqlerrm;
    end;
  end if;
  return NEW;
end $$;

create or replace function public.trg_notify_test_drive()
returns trigger language plpgsql security definer
set search_path = public, pg_temp
as $$
begin
  if auth.uid() is null
     and coalesce(current_setting('crm.skip_notifications', true), '') <> 'on' then
    begin
      perform public.crm_push('test_drive_new', 'Booking test drive baru',
        NEW.full_name || ' · ' || NEW.vehicle_model || ' ' || NEW.vehicle_variant
          || ' · ' || to_char(NEW.preferred_date, 'DD Mon YYYY')
          || ' ' || to_char(NEW.preferred_time, 'HH24:MI'),
        'test_drive', NEW.id, NEW.customer_id, 'td_new:' || NEW.id);
    exception when others then
      raise warning 'crm notify (test_drive_new) gagal: %', sqlerrm;
    end;
  end if;
  return NEW;
end $$;

create or replace function public.trg_notify_credit_simulation()
returns trigger language plpgsql security definer
set search_path = public, pg_temp
as $$
begin
  if auth.uid() is null
     and coalesce(current_setting('crm.skip_notifications', true), '') <> 'on' then
    begin
      perform public.crm_push('credit_simulation_new', 'Simulasi kredit baru',
        NEW.full_name || ' · ' || NEW.vehicle_model || ' ' || NEW.vehicle_variant
          || ' · tenor ' || NEW.tenor_months || ' bln',
        'credit_simulation', NEW.id, NEW.customer_id, 'cs_new:' || NEW.id);
    exception when others then
      raise warning 'crm notify (credit_simulation_new) gagal: %', sqlerrm;
    end;
  end if;
  return NEW;
end $$;

-- Klik WhatsApp: hanya yang bisa dilacak ke seorang lead (customer_id, atau
-- lewat simulation_id / booking_id). Klik anonim tidak membuat notifikasi.
-- Maksimal 1 notifikasi per lead per jam.
create or replace function public.trg_notify_whatsapp_click()
returns trigger language plpgsql security definer
set search_path = public, pg_temp
as $$
declare v_cust uuid; v_name text;
begin
  if auth.uid() is null
     and coalesce(current_setting('crm.skip_notifications', true), '') <> 'on' then
    begin
      v_cust := coalesce(
        NEW.customer_id,
        (select s.customer_id from public.credit_simulations s where s.id = NEW.simulation_id),
        (select b.customer_id from public.test_drive_bookings b where b.id = NEW.booking_id));
      if v_cust is not null then
        select full_name into v_name from public.customer_leads where id = v_cust;
        if v_name is not null then
          perform public.crm_push('whatsapp_click', 'Klik WhatsApp',
            v_name || ' membuka WhatsApp' || coalesce(' · ' || NEW.vehicle_model, ''),
            'whatsapp_click', NEW.id, v_cust,
            'wa:' || v_cust || ':' ||
              to_char(NEW.clicked_at at time zone 'Asia/Makassar', 'YYYYMMDDHH24'));
        end if;
      end if;
    exception when others then
      raise warning 'crm notify (whatsapp_click) gagal: %', sqlerrm;
    end;
  end if;
  return NEW;
end $$;

revoke all on function public.trg_notify_lead_new()          from public, anon, authenticated;
revoke all on function public.trg_notify_test_drive()        from public, anon, authenticated;
revoke all on function public.trg_notify_credit_simulation() from public, anon, authenticated;
revoke all on function public.trg_notify_whatsapp_click()    from public, anon, authenticated;

create or replace trigger trg_notify_lead_new
  after insert on public.customer_leads
  for each row execute function public.trg_notify_lead_new();

create or replace trigger trg_notify_test_drive
  after insert on public.test_drive_bookings
  for each row execute function public.trg_notify_test_drive();

create or replace trigger trg_notify_credit_simulation
  after insert on public.credit_simulations
  for each row execute function public.trg_notify_credit_simulation();

create or replace trigger trg_notify_whatsapp_click
  after insert on public.whatsapp_clicks
  for each row execute function public.trg_notify_whatsapp_click();

-- ---------------------------------------------------------------------
-- 5) Pengingat berbasis waktu: follow-up hari ini, follow-up terlambat,
--    dan appointment. Dipanggil CRM saat dibuka dan tiap 5 menit selama
--    terbuka. Aman dipanggil berulang (dedupe_key). Zona waktu Bali (WITA).
-- ---------------------------------------------------------------------
create or replace function public.crm_sync_reminders(p_lookback_days int default 14)
returns jsonb
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v_today date := (now() at time zone 'Asia/Makassar')::date;
  r record; n int;
  v_due int := 0; v_over int := 0; v_appt int := 0;
begin
  if not public.is_admin() then raise exception 'forbidden'; end if;

  -- follow-up lead (kolom follow_up_at / follow_up_done sudah ada)
  for r in
    select id, full_name, follow_up_at
      from public.customer_leads
     where follow_up_done = false
       and follow_up_at is not null
       and follow_up_at >= now() - make_interval(days => greatest(p_lookback_days, 1))
       and (follow_up_at at time zone 'Asia/Makassar')::date <= v_today
     limit 500
  loop
    if r.follow_up_at < now() then
      n := public.crm_push('followup_overdue', 'Follow-up terlambat',
             r.full_name || ' · dijadwalkan '
               || to_char(r.follow_up_at at time zone 'Asia/Makassar', 'DD Mon HH24:MI'),
             'lead', r.id, r.id,
             'fu_over:' || r.id || ':' || extract(epoch from r.follow_up_at)::bigint);
      v_over := v_over + n;
    else
      n := public.crm_push('followup_due', 'Follow-up hari ini',
             r.full_name || ' · pukul '
               || to_char(r.follow_up_at at time zone 'Asia/Makassar', 'HH24:MI'),
             'lead', r.id, r.id, 'fu_due:' || r.id || ':' || v_today);
      v_due := v_due + n;
    end if;
  end loop;

  -- appointment yang akan dimulai dalam jendela pengingatnya
  for r in
    select a.id, a.title, a.starts_at, a.customer_id, c.full_name
      from public.crm_appointments a
      left join public.customer_leads c on c.id = a.customer_id
     where a.status = 'scheduled'
       and a.starts_at > now()
       and a.starts_at <= now() + make_interval(mins => a.remind_before_minutes)
     limit 200
  loop
    n := public.crm_push('appointment_reminder', 'Appointment segera dimulai',
           r.title || ' · pukul '
             || to_char(r.starts_at at time zone 'Asia/Makassar', 'HH24:MI')
             || coalesce(' · ' || r.full_name, ''),
           'appointment', r.id, r.customer_id,
           'ap:' || r.id || ':' || extract(epoch from r.starts_at)::bigint);
    v_appt := v_appt + n;
  end loop;

  return jsonb_build_object('followup_due', v_due, 'followup_overdue', v_over,
                            'appointment', v_appt);
end $$;

revoke all on function public.crm_sync_reminders(int) from public, anon, authenticated;
grant execute on function public.crm_sync_reminders(int) to authenticated;

-- Notifikasi follow-up otomatis ditandai dibaca bila follow-up selesai / dijadwal ulang
create or replace function public.trg_followup_resolve()
returns trigger language plpgsql security definer
set search_path = public, pg_temp
as $$
begin
  if (NEW.follow_up_done and not OLD.follow_up_done)
     or NEW.follow_up_at is distinct from OLD.follow_up_at then
    begin
      update public.crm_notifications
         set read_at = now()
       where customer_id = NEW.id
         and type in ('followup_due','followup_overdue')
         and read_at is null;
    exception when others then
      raise warning 'crm followup resolve gagal: %', sqlerrm;
    end;
  end if;
  return NEW;
end $$;

revoke all on function public.trg_followup_resolve() from public, anon, authenticated;

create or replace trigger trg_followup_resolve
  after update of follow_up_done, follow_up_at on public.customer_leads
  for each row execute function public.trg_followup_resolve();

-- ---------------------------------------------------------------------
-- 6) Realtime: hanya tabel notifikasi (RLS tetap berlaku)
-- ---------------------------------------------------------------------
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
     where pubname = 'supabase_realtime'
       and schemaname = 'public' and tablename = 'crm_notifications'
  ) then
    alter publication supabase_realtime add table public.crm_notifications;
  end if;
end $$;

-- Tandai dibaca / tandai semua dibaca dilakukan langsung dari CRM dengan
-- UPDATE read_at (tanpa fungsi tambahan); RLS membatasi ke akun admin.

-- =====================================================================
-- OPSIONAL, TIDAK termasuk migrasi ini (perlu persetujuan terpisah):
--  (a) Hapus kolom customer_leads.assigned_to yang saya tambahkan di
--      migrasi sebelumnya dan tidak dipakai di versi personal ini.
--      Kolom itu baru dibuat dan masih kosong. Perintahnya:
--        alter table public.customer_leads drop column if exists assigned_to;
--  (b) pg_cron untuk menjalankan crm_sync_reminders saat CRM tertutup.
-- =====================================================================

-- =====================================================================
-- ROLLBACK (hanya menghapus objek baru dari draf ini)
-- =====================================================================
-- drop trigger if exists trg_followup_resolve on public.customer_leads;
-- drop trigger if exists trg_notify_lead_new on public.customer_leads;
-- drop trigger if exists trg_notify_test_drive on public.test_drive_bookings;
-- drop trigger if exists trg_notify_credit_simulation on public.credit_simulations;
-- drop trigger if exists trg_notify_whatsapp_click on public.whatsapp_clicks;
-- alter publication supabase_realtime drop table public.crm_notifications;
-- drop function if exists public.crm_sync_reminders(int);
-- drop function if exists public.trg_followup_resolve();
-- drop function if exists public.trg_notify_whatsapp_click();
-- drop function if exists public.trg_notify_credit_simulation();
-- drop function if exists public.trg_notify_test_drive();
-- drop function if exists public.trg_notify_lead_new();
-- drop function if exists public.crm_push(text,text,text,text,uuid,uuid,text);
-- drop table if exists public.crm_notifications;
-- drop table if exists public.crm_appointments;
