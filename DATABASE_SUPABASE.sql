-- ============================================================================
-- DATABASE_SUPABASE.sql
-- CV HAGYA KYANO — Sistem Informasi Manajemen Perusahaan
-- Skema lengkap: tabel, indeks, trigger, Row Level Security (RLS),
-- bucket privat "arsip-perusahaan", dan kebijakan storage.
--
-- CARA PEMAKAIAN:
--   1. Buka Supabase Dashboard → SQL Editor → New query.
--   2. Salin SELURUH isi file ini, lalu Run. Aman dijalankan ulang (idempoten).
--   3. Buat pengguna admin pertama: Authentication → Users → "Send invitation"
--      atau "Add user" (email + password).
--   4. Setelah pengguna dibuat, jadikan Super Admin dengan mengganti email
--      pada bagian SEED di bawah lalu jalankan blok tersebut.
--
-- KEAMANAN:
--   * Seluruh tabel sensitif dilindungi RLS — anon (publik) hanya dapat
--     membaca data yang sengaja dipublikasikan.
--   * Bucket arsip-perusahaan bersifat PRIVAT; unduhan lewat signed URL.
--   * Jangan pernah menaruh service_role key di frontend.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 0. EKSTENSI
-- ---------------------------------------------------------------------------
create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------------------
-- 1. TABEL: profiles (peran & hak akses pengguna)
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  email       text,
  username    text unique,
  full_name   text,
  role        text not null default 'staf'
              check (role in ('superadmin','administrator','manajer','staf','pimpinan')),
  active      boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- Fungsi pembantu: ambil peran pengguna yang sedang login
create or replace function public.current_role()
returns text language sql stable security definer set search_path = public as $$
  select role from public.profiles where id = auth.uid();
$$;

create or replace function public.is_admin_role()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce(public.current_role() in ('superadmin','administrator'), false);
$$;

-- ---------------------------------------------------------------------------
-- 2. TABEL UTAMA
-- ---------------------------------------------------------------------------
create table if not exists public.projects (
  id          uuid primary key default gen_random_uuid(),
  number      text,
  name        text not null,
  agency      text,
  location    text,
  year        text,
  value       numeric(18,2) default 0,
  contract_no text,
  start_date  date,
  end_date    date,
  manager     text,
  status      text default 'Persiapan',
  progress    int default 0 check (progress between 0 and 100),
  published   boolean default false,
  notes       text,
  history     jsonb default '[]',
  created_by  uuid references auth.users(id),
  updated_by  uuid references auth.users(id),
  deleted_at  timestamptz,
  deleted_by  text,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create table if not exists public.experiences (
  id          uuid primary key default gen_random_uuid(),
  category    text not null default 'Konstruksi'
              check (category in ('Konstruksi','Pengadaan (Leveransir)')),
  name        text not null,
  agency      text,
  location    text,
  year        text,
  contract_no text,
  value       numeric(18,2) default 0,
  status      text default 'Selesai (100%)',
  progress    int default 100 check (progress between 0 and 100),
  published   boolean default true,
  photos      jsonb default '[]',
  notes       text,
  created_by  uuid references auth.users(id),
  updated_by  uuid references auth.users(id),
  deleted_at  timestamptz,
  deleted_by  text,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- Dokumen proyek (folder digital per proyek) — berkas di bucket privat
create table if not exists public.project_documents (
  id           uuid primary key default gen_random_uuid(),
  project_id   uuid references public.projects(id) on delete cascade,
  category     text not null,
  name         text not null,
  size         bigint default 0,
  mime         text,
  ext          text,
  storage_path text not null,          -- path di bucket arsip-perusahaan
  archived     boolean default false,
  note         text,
  uploaded_by  text,
  deleted_at   timestamptz,
  created_at   timestamptz not null default now()
);

-- Dokumen perusahaan (legalitas, proposal, RAB perusahaan, dll.)
create table if not exists public.company_documents (
  id           uuid primary key default gen_random_uuid(),
  category     text not null,
  name         text not null,
  size         bigint default 0,
  mime         text,
  ext          text,
  storage_path text not null,
  archived     boolean default false,
  note         text,
  uploaded_by  text,
  deleted_at   timestamptz,
  created_at   timestamptz not null default now()
);

-- Keuangan proyek: anggaran / pemasukan (termin) / pengeluaran
create table if not exists public.project_finances (
  id         uuid primary key default gen_random_uuid(),
  project_id uuid references public.projects(id) on delete cascade,
  type       text not null check (type in ('anggaran','pemasukan','pengeluaran')),
  amount     numeric(18,2) not null default 0,
  date       date default current_date,
  method     text,
  note       text,
  created_by text,
  deleted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Riwayat progres pekerjaan per proyek
create table if not exists public.project_progress (
  id          uuid primary key default gen_random_uuid(),
  project_id  uuid references public.projects(id) on delete cascade,
  progress    int check (progress between 0 and 100),
  status      text,
  note        text,
  recorded_by text,
  recorded_at timestamptz not null default now()
);

-- Log aktivitas pengguna (audit trail)
create table if not exists public.activity_logs (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid references auth.users(id),
  user_label text,
  action     text not null,
  detail     text,
  created_at timestamptz not null default now()
);

-- Pengaturan situs (konten CMS, tema, menu, seo, modul, background)
create table if not exists public.site_settings (
  id         int primary key default 1 check (id = 1),
  data       jsonb not null default '{}',
  updated_by text,
  updated_at timestamptz not null default now()
);

-- Halaman kustom yang dibuat admin
create table if not exists public.pages (
  id          uuid primary key default gen_random_uuid(),
  slug        text unique not null,
  title       text not null,
  body        text default '',
  published   boolean default true,
  show_in_menu boolean default true,
  created_by  uuid references auth.users(id),
  deleted_at  timestamptz,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create table if not exists public.news (
  id         uuid primary key default gen_random_uuid(),
  title      text not null,
  date       date default current_date,
  summary    text,
  body       text,
  published  boolean default false,
  created_by uuid references auth.users(id),
  deleted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.gallery (
  id         uuid primary key default gen_random_uuid(),
  title      text,
  caption    text,
  src        text,                        -- URL eksternal (visual referensi)
  storage_path text,                      -- atau path di bucket (unggahan)
  created_by uuid references auth.users(id),
  deleted_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.messages (
  id         uuid primary key default gen_random_uuid(),
  name       text not null,
  email      text,
  phone      text,
  subject    text,
  body       text not null,
  read       boolean default false,
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- 3. INDEKS
-- ---------------------------------------------------------------------------
create index if not exists idx_projects_year     on public.projects(year);
create index if not exists idx_projects_status   on public.projects(status) where deleted_at is null;
create index if not exists idx_projects_deleted  on public.projects(deleted_at);
create index if not exists idx_exp_year          on public.experiences(year);
create index if not exists idx_exp_category      on public.experiences(category);
create index if not exists idx_docs_project      on public.project_documents(project_id);
create index if not exists idx_finance_project   on public.project_finances(project_id);
create index if not exists idx_progress_project  on public.project_progress(project_id);
create index if not exists idx_logs_created      on public.activity_logs(created_at desc);

-- ---------------------------------------------------------------------------
-- 4. TRIGGER updated_at
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end $$;

do $$
declare t text;
begin
  foreach t in array array['projects','experiences','project_finances','pages','news','profiles'] loop
    execute format('drop trigger if exists trg_%s_updated on public.%I;', t, t);
    execute format('create trigger trg_%s_updated before update on public.%I for each row execute function public.set_updated_at();', t, t);
  end loop;
end $$;

-- ---------------------------------------------------------------------------
-- 5. ROW LEVEL SECURITY (RLS)
-- ---------------------------------------------------------------------------
alter table public.profiles          enable row level security;
alter table public.projects          enable row level security;
alter table public.experiences       enable row level security;
alter table public.project_documents enable row level security;
alter table public.company_documents enable row level security;
alter table public.project_finances  enable row level security;
alter table public.project_progress  enable row level security;
alter table public.activity_logs     enable row level security;
alter table public.site_settings     enable row level security;
alter table public.pages             enable row level security;
alter table public.news              enable row level security;
alter table public.gallery           enable row level security;
alter table public.messages          enable row level security;

-- ---- profiles ---------------------------------------------------------------
drop policy if exists prof_read_auth on public.profiles;
create policy prof_read_auth on public.profiles
  for select to authenticated using (true);
drop policy if exists prof_upsert_self on public.profiles;
create policy prof_upsert_self on public.profiles
  for insert to authenticated with check (id = auth.uid());
drop policy if exists prof_update_self on public.profiles;
create policy prof_update_self on public.profiles
  for update to authenticated using (id = auth.uid() or public.is_admin_role());

-- ---- projects (publik hanya yang published; tulis admin/manajer) -------------
drop policy if exists proj_read on public.projects;
create policy proj_read on public.projects
  for select using (
    (deleted_at is null and published = true)
    or (auth.uid() is not null and deleted_at is null)
  );
drop policy if exists proj_write on public.projects;
create policy proj_write on public.projects
  for all to authenticated
  using (public.current_role() in ('superadmin','administrator','manajer'))
  with check (public.current_role() in ('superadmin','administrator','manajer'));

-- ---- experiences -------------------------------------------------------------
drop policy if exists exp_read on public.experiences;
create policy exp_read on public.experiences
  for select using (
    (deleted_at is null and published = true)
    or (auth.uid() is not null and deleted_at is null)
  );
drop policy if exists exp_write on public.experiences;
create policy exp_write on public.experiences
  for all to authenticated
  using (public.current_role() in ('superadmin','administrator','manajer','staf'))
  with check (public.current_role() in ('superadmin','administrator','manajer','staf'));

-- ---- dokumen (PROYEK & PERUSAHAAN) — privat penuh, tanpa akses anon ----------
drop policy if exists docs_read on public.project_documents;
create policy docs_read on public.project_documents
  for select to authenticated
  using (deleted_at is null and public.current_role() in ('superadmin','administrator','manajer','staf','pimpinan'));
drop policy if exists docs_write on public.project_documents;
create policy docs_write on public.project_documents
  for all to authenticated
  using (public.current_role() in ('superadmin','administrator','manajer','staf'))
  with check (public.current_role() in ('superadmin','administrator','manajer','staf'));

drop policy if exists cdocs_read on public.company_documents;
create policy cdocs_read on public.company_documents
  for select to authenticated
  using (deleted_at is null and public.current_role() in ('superadmin','administrator','manajer','staf','pimpinan'));
drop policy if exists cdocs_write on public.company_documents;
create policy cdocs_write on public.company_documents
  for all to authenticated
  using (public.current_role() in ('superadmin','administrator','manajer','staf'))
  with check (public.current_role() in ('superadmin','administrator','manajer','staf'));

-- ---- keuangan — hanya peran internal, tanpa anon ------------------------------
drop policy if exists fin_read on public.project_finances;
create policy fin_read on public.project_finances
  for select to authenticated
  using (deleted_at is null);
drop policy if exists fin_write on public.project_finances;
create policy fin_write on public.project_finances
  for all to authenticated
  using (public.current_role() in ('superadmin','administrator','manajer'))
  with check (public.current_role() in ('superadmin','administrator','manajer'));

-- ---- progres ------------------------------------------------------------------
drop policy if exists prog_read on public.project_progress;
create policy prog_read on public.project_progress
  for select to authenticated using (true);
drop policy if exists prog_write on public.project_progress;
create policy prog_write on public.project_progress
  for all to authenticated
  with check (public.current_role() in ('superadmin','administrator','manajer'));

-- ---- log aktivitas — tulis oleh siapa pun yang login, baca admin saja ---------
drop policy if exists logs_insert on public.activity_logs;
create policy logs_insert on public.activity_logs
  for insert to authenticated with check (true);
drop policy if exists logs_read on public.activity_logs;
create policy logs_read on public.activity_logs
  for select to authenticated using (public.is_admin_role() or public.current_role() = 'superadmin');

-- ---- site_settings — publik bisa baca (konten/tema), admin bisa tulis ---------
drop policy if exists settings_read on public.site_settings;
create policy settings_read on public.site_settings
  for select using (true);
drop policy if exists settings_write on public.site_settings;
create policy settings_write on public.site_settings
  for all to authenticated
  using (public.is_admin_role() or public.current_role() = 'superadmin')
  with check (public.is_admin_role() or public.current_role() = 'superadmin');

-- ---- pages --------------------------------------------------------------------
drop policy if exists pages_read on public.pages;
create policy pages_read on public.pages
  for select using ((deleted_at is null and published = true) or (auth.uid() is not null and deleted_at is null));
drop policy if exists pages_write on public.pages;
create policy pages_write on public.pages
  for all to authenticated
  using (public.is_admin_role() or public.current_role() = 'superadmin')
  with check (public.is_admin_role() or public.current_role() = 'superadmin');

-- ---- news ---------------------------------------------------------------------
drop policy if exists news_read on public.news;
create policy news_read on public.news
  for select using ((deleted_at is null and published = true) or (auth.uid() is not null and deleted_at is null));
drop policy if exists news_write on public.news;
create policy news_write on public.news
  for all to authenticated
  using (public.current_role() in ('superadmin','administrator','manajer'))
  with check (public.current_role() in ('superadmin','administrator','manajer'));

-- ---- gallery ------------------------------------------------------------------
drop policy if exists gal_read on public.gallery;
create policy gal_read on public.gallery
  for select using (deleted_at is null);
drop policy if exists gal_write on public.gallery;
create policy gal_write on public.gallery
  for all to authenticated
  using (public.current_role() in ('superadmin','administrator','manajer','staf'))
  with check (public.current_role() in ('superadmin','administrator','manajer','staf'));

-- ---- messages — anon hanya BOLEH INSERT (formulir kontak), sisanya internal ----
drop policy if exists msg_insert on public.messages;
create policy msg_insert on public.messages
  for insert to anon, authenticated with check (true);
drop policy if exists msg_read on public.messages;
create policy msg_read on public.messages
  for select to authenticated
  using (deleted_at is null and public.is_admin_role());
drop policy if exists msg_update on public.messages;
create policy msg_update on public.messages
  for update to authenticated
  using (public.is_admin_role());
drop policy if exists msg_delete on public.messages;
create policy msg_delete on public.messages
  for delete to authenticated
  using (public.is_admin_role());

-- ---------------------------------------------------------------------------
-- 6. BUCKET PRIVAT "arsip-perusahaan" + KEBIJAKAN STORAGE
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('arsip-perusahaan', 'arsip-perusahaan', false)
on conflict (id) do nothing;

drop policy if exists arsip_read on storage.objects;
create policy arsip_read on storage.objects
  for select to authenticated
  using (bucket_id = 'arsip-perusahaan');

drop policy if exists arsip_insert on storage.objects;
create policy arsip_insert on storage.objects
  for insert to authenticated
  with check (bucket_id = 'arsip-perusahaan');

drop policy if exists arsip_update on storage.objects;
create policy arsip_update on storage.objects
  for update to authenticated
  using (bucket_id = 'arsip-perusahaan');

drop policy if exists arsip_delete on storage.objects;
create policy arsip_delete on storage.objects
  for delete to authenticated
  using (bucket_id = 'arsip-perusahaan' and public.is_admin_role());

-- Catatan: pengunjung publik TIDAK memiliki kebijakan apa pun pada bucket ini.
-- Unduhan dokumen privat dilakukan aplikasi via createSignedUrl (berlaku 10 menit).

-- ---------------------------------------------------------------------------
-- 7. SEED AWAL (opsional — sesuaikan email admin Anda)
-- ---------------------------------------------------------------------------
-- Ganti email di bawah dengan email akun admin yang sudah dibuat di
-- Authentication → Users, lalu jalankan blok ini:
--
-- insert into public.profiles (id, email, username, full_name, role)
-- select id, email, split_part(email,'@',1), coalesce(full_name, email), 'superadmin'
-- from auth.users where email = 'admin@cvhagyakyano.co.id'
-- on conflict (id) do update set role = 'superadmin', updated_at = now();
--
-- insert into public.site_settings (id, data) values (1, '{}')
-- on conflict (id) do nothing;

-- ============================================================================
-- SELESAI. Verifikasi cepat:
--   select * from public.current_role();            -- peran user login
--   select id, name from storage.buckets;           -- bucket arsip-perusahaan
--   select tablename, policyname from pg_policies
--     where schemaname='public' order by tablename;
-- ============================================================================
