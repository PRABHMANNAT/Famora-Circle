-- Circle by Swasth — Supabase MVP schema
-- Run in a NEW Supabase project's SQL Editor.
-- This schema intentionally stores daily summaries for the fast MVP.
-- Add raw high-frequency wearable samples only after the product is validated.

create extension if not exists pgcrypto;

-- ---------- ENUMS ----------

do $$ begin
  create type public.household_role as enum ('admin', 'member');
exception when duplicate_object then null;
end $$;

do $$ begin
  create type public.family_relationship as enum (
    'self', 'partner', 'child', 'parent', 'sibling', 'grandparent', 'other'
  );
exception when duplicate_object then null;
end $$;

do $$ begin
  create type public.data_source as enum (
    'manual', 'apple_health', 'samsung_health', 'imported'
  );
exception when duplicate_object then null;
end $$;

do $$ begin
  create type public.grant_status as enum ('pending', 'active', 'revoked', 'expired');
exception when duplicate_object then null;
end $$;

do $$ begin
  create type public.medication_log_status as enum ('taken', 'skipped', 'missed');
exception when duplicate_object then null;
end $$;

do $$ begin
  create type public.record_kind as enum (
    'prescription', 'pathology', 'imaging', 'discharge_summary',
    'referral', 'vaccination', 'insurance', 'other'
  );
exception when duplicate_object then null;
end $$;

do $$ begin
  create type public.note_visibility as enum ('shared_with_patient', 'doctor_only');
exception when duplicate_object then null;
end $$;

-- ---------- CORE USERS / HOUSEHOLDS ----------

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  avatar_url text,
  phone text,
  timezone text not null default 'Australia/Sydney',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.households (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.household_members (
  household_id uuid not null references public.households(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role public.household_role not null default 'member',
  joined_at timestamptz not null default now(),
  primary key (household_id, user_id)
);

-- A person is the health-data subject. A dependent can exist without an app login.
create table if not exists public.people (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  linked_user_id uuid references auth.users(id) on delete set null,
  created_by uuid not null references auth.users(id),
  full_name text not null,
  relationship public.family_relationship not null default 'other',
  date_of_birth date,
  sex_at_birth text,
  avatar_path text,
  is_dependent boolean not null default false,
  share_with_household boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (household_id, linked_user_id)
);

create table if not exists public.household_invitations (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  email text not null,
  role public.household_role not null default 'member',
  token uuid not null default gen_random_uuid() unique,
  invited_by uuid not null references auth.users(id),
  expires_at timestamptz not null default (now() + interval '7 days'),
  accepted_at timestamptz,
  created_at timestamptz not null default now()
);

-- ---------- DOCTOR ACCESS ----------

create table if not exists public.doctor_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  provider_number text,
  specialty text,
  practice_name text,
  verified boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.doctor_access_grants (
  id uuid primary key default gen_random_uuid(),
  person_id uuid not null references public.people(id) on delete cascade,
  doctor_user_id uuid not null references auth.users(id) on delete cascade,
  granted_by uuid not null references auth.users(id),
  status public.grant_status not null default 'pending',
  -- Example: {"metrics":true,"symptoms":true,"medications":true,
  --           "conditions":true,"records":false,"notes":true}
  scope jsonb not null default
    '{"metrics":true,"symptoms":true,"medications":true,"conditions":true,"records":false,"notes":true}'::jsonb,
  valid_until timestamptz,
  revoked_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (person_id, doctor_user_id)
);

-- ---------- DEVICES / WEARABLE SYNC ----------

create table if not exists public.connected_devices (
  id uuid primary key default gen_random_uuid(),
  person_id uuid not null references public.people(id) on delete cascade,
  platform public.data_source not null,
  device_name text,
  external_device_id text,
  last_synced_at timestamptz,
  sync_cursor text,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  unique (person_id, platform, external_device_id)
);

-- Fast dashboard table. One canonical daily row per person.
create table if not exists public.daily_health_snapshots (
  id uuid primary key default gen_random_uuid(),
  person_id uuid not null references public.people(id) on delete cascade,
  snapshot_date date not null,
  steps integer,
  active_energy_kcal numeric(10,2),
  exercise_minutes integer,
  sleep_minutes integer,
  resting_heart_rate numeric(8,2),
  average_heart_rate numeric(8,2),
  hrv_ms numeric(8,2),
  oxygen_saturation_pct numeric(6,3),
  weight_kg numeric(8,3),
  workouts_count integer,
  sleep_score integer check (sleep_score between 0 and 100),
  activity_score integer check (activity_score between 0 and 100),
  recovery_score integer check (recovery_score between 0 and 100),
  primary_source public.data_source not null default 'manual',
  source_breakdown jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (person_id, snapshot_date)
);

-- Optional point/interval measurements. Keep this limited in the MVP.
create table if not exists public.health_measurements (
  id uuid primary key default gen_random_uuid(),
  person_id uuid not null references public.people(id) on delete cascade,
  metric_type text not null,
  value_numeric numeric,
  value_text text,
  unit text,
  measured_at timestamptz not null,
  ended_at timestamptz,
  source public.data_source not null default 'manual',
  source_record_id text,
  metadata jsonb not null default '{}'::jsonb,
  recorded_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);

create unique index if not exists health_measurements_source_unique
  on public.health_measurements(person_id, source, source_record_id)
  where source_record_id is not null;

-- ---------- MANUAL HEALTH CONTEXT ----------

create table if not exists public.symptom_logs (
  id uuid primary key default gen_random_uuid(),
  person_id uuid not null references public.people(id) on delete cascade,
  symptom text not null,
  severity smallint check (severity between 0 and 10),
  notes text,
  occurred_at timestamptz not null default now(),
  source public.data_source not null default 'manual',
  recorded_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create table if not exists public.medications (
  id uuid primary key default gen_random_uuid(),
  person_id uuid not null references public.people(id) on delete cascade,
  name text not null,
  dosage text,
  frequency text,
  instructions text,
  start_date date,
  end_date date,
  is_active boolean not null default true,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.medication_logs (
  id uuid primary key default gen_random_uuid(),
  medication_id uuid not null references public.medications(id) on delete cascade,
  person_id uuid not null references public.people(id) on delete cascade,
  status public.medication_log_status not null,
  scheduled_at timestamptz,
  taken_at timestamptz,
  notes text,
  recorded_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create table if not exists public.conditions (
  id uuid primary key default gen_random_uuid(),
  person_id uuid not null references public.people(id) on delete cascade,
  name text not null,
  status text not null default 'active',
  diagnosed_on date,
  notes text,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.medical_records (
  id uuid primary key default gen_random_uuid(),
  person_id uuid not null references public.people(id) on delete cascade,
  title text not null,
  kind public.record_kind not null default 'other',
  storage_path text not null,
  mime_type text,
  file_size_bytes bigint,
  recorded_on date,
  provider_name text,
  notes text,
  uploaded_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create table if not exists public.doctor_notes (
  id uuid primary key default gen_random_uuid(),
  person_id uuid not null references public.people(id) on delete cascade,
  doctor_user_id uuid not null references auth.users(id),
  note text not null,
  visibility public.note_visibility not null default 'shared_with_patient',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.alerts (
  id uuid primary key default gen_random_uuid(),
  person_id uuid not null references public.people(id) on delete cascade,
  severity text not null check (severity in ('info', 'warning', 'urgent')),
  rule_key text not null,
  title text not null,
  message text not null,
  triggered_at timestamptz not null default now(),
  resolved_at timestamptz,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- Append from trusted Edge Functions/service role. No client policies are added.
create table if not exists public.audit_events (
  id bigint generated always as identity primary key,
  actor_user_id uuid references auth.users(id),
  person_id uuid references public.people(id) on delete set null,
  action text not null,
  entity_type text,
  entity_id uuid,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- ---------- INDEXES ----------

create index if not exists people_household_idx
  on public.people(household_id);

create index if not exists snapshots_person_date_idx
  on public.daily_health_snapshots(person_id, snapshot_date desc);

create index if not exists measurements_person_time_idx
  on public.health_measurements(person_id, measured_at desc);

create index if not exists symptoms_person_time_idx
  on public.symptom_logs(person_id, occurred_at desc);

create index if not exists med_logs_person_time_idx
  on public.medication_logs(person_id, coalesce(taken_at, scheduled_at) desc);

create index if not exists grants_doctor_idx
  on public.doctor_access_grants(doctor_user_id, status);

-- ---------- UPDATED-AT TRIGGER ----------

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

do $$ begin
  create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();
exception when duplicate_object then null;
end $$;

do $$ begin
  create trigger households_set_updated_at
  before update on public.households
  for each row execute function public.set_updated_at();
exception when duplicate_object then null;
end $$;

do $$ begin
  create trigger people_set_updated_at
  before update on public.people
  for each row execute function public.set_updated_at();
exception when duplicate_object then null;
end $$;

do $$ begin
  create trigger doctor_profiles_set_updated_at
  before update on public.doctor_profiles
  for each row execute function public.set_updated_at();
exception when duplicate_object then null;
end $$;

do $$ begin
  create trigger doctor_grants_set_updated_at
  before update on public.doctor_access_grants
  for each row execute function public.set_updated_at();
exception when duplicate_object then null;
end $$;

do $$ begin
  create trigger snapshots_set_updated_at
  before update on public.daily_health_snapshots
  for each row execute function public.set_updated_at();
exception when duplicate_object then null;
end $$;

do $$ begin
  create trigger medications_set_updated_at
  before update on public.medications
  for each row execute function public.set_updated_at();
exception when duplicate_object then null;
end $$;

do $$ begin
  create trigger conditions_set_updated_at
  before update on public.conditions
  for each row execute function public.set_updated_at();
exception when duplicate_object then null;
end $$;

do $$ begin
  create trigger doctor_notes_set_updated_at
  before update on public.doctor_notes
  for each row execute function public.set_updated_at();
exception when duplicate_object then null;
end $$;

-- ---------- AUTH PROFILE TRIGGER ----------

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'full_name', ''))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- ---------- SECURITY HELPER FUNCTIONS ----------

create or replace function public.is_household_member(
  p_household_id uuid,
  p_user_id uuid default auth.uid()
)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.household_members hm
    where hm.household_id = p_household_id
      and hm.user_id = p_user_id
  );
$$;

create or replace function public.is_household_admin(
  p_household_id uuid,
  p_user_id uuid default auth.uid()
)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.household_members hm
    where hm.household_id = p_household_id
      and hm.user_id = p_user_id
      and hm.role = 'admin'
  );
$$;

create or replace function public.shares_household_with(
  p_other_user_id uuid,
  p_user_id uuid default auth.uid()
)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.household_members me
    join public.household_members them
      on them.household_id = me.household_id
    where me.user_id = p_user_id
      and them.user_id = p_other_user_id
  );
$$;

create or replace function public.can_edit_person(
  p_person_id uuid,
  p_user_id uuid default auth.uid()
)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.people p
    where p.id = p_person_id
      and (
        p.linked_user_id = p_user_id
        or (
          p.is_dependent = true
          and (
            p.created_by = p_user_id
            or public.is_household_admin(p.household_id, p_user_id)
          )
        )
      )
  );
$$;

create or replace function public.has_active_doctor_grant(
  p_person_id uuid,
  p_doctor_user_id uuid default auth.uid(),
  p_scope_key text default null
)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.doctor_access_grants g
    where g.person_id = p_person_id
      and g.doctor_user_id = p_doctor_user_id
      and g.status = 'active'
      and (g.valid_until is null or g.valid_until > now())
      and (
        p_scope_key is null
        or coalesce((g.scope ->> p_scope_key)::boolean, false)
      )
  );
$$;

create or replace function public.can_view_person(
  p_person_id uuid,
  p_user_id uuid default auth.uid()
)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.people p
    where p.id = p_person_id
      and (
        public.can_edit_person(p.id, p_user_id)
        or (
          p.share_with_household = true
          and public.is_household_member(p.household_id, p_user_id)
        )
        or public.has_active_doctor_grant(p.id, p_user_id, null)
      )
  );
$$;

grant execute on function public.is_household_member(uuid, uuid) to authenticated;
grant execute on function public.is_household_admin(uuid, uuid) to authenticated;
grant execute on function public.shares_household_with(uuid, uuid) to authenticated;
grant execute on function public.can_edit_person(uuid, uuid) to authenticated;
grant execute on function public.has_active_doctor_grant(uuid, uuid, text) to authenticated;
grant execute on function public.can_view_person(uuid, uuid) to authenticated;

-- ---------- HOUSEHOLD CREATION RPC ----------

create or replace function public.create_household_with_self(
  p_household_name text,
  p_person_name text
)
returns table (household_id uuid, person_id uuid)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_household_id uuid;
  v_person_id uuid;
begin
  if auth.uid() is null then
    raise exception 'Authentication required';
  end if;

  insert into public.households (name, created_by)
  values (trim(p_household_name), auth.uid())
  returning id into v_household_id;

  insert into public.household_members (household_id, user_id, role)
  values (v_household_id, auth.uid(), 'admin');

  insert into public.people (
    household_id, linked_user_id, created_by, full_name,
    relationship, is_dependent, share_with_household
  )
  values (
    v_household_id, auth.uid(), auth.uid(), trim(p_person_name),
    'self', false, true
  )
  returning id into v_person_id;

  return query select v_household_id, v_person_id;
end;
$$;

grant execute on function public.create_household_with_self(text, text) to authenticated;

-- ---------- ROW LEVEL SECURITY ----------

alter table public.profiles enable row level security;
alter table public.households enable row level security;
alter table public.household_members enable row level security;
alter table public.people enable row level security;
alter table public.household_invitations enable row level security;
alter table public.doctor_profiles enable row level security;
alter table public.doctor_access_grants enable row level security;
alter table public.connected_devices enable row level security;
alter table public.daily_health_snapshots enable row level security;
alter table public.health_measurements enable row level security;
alter table public.symptom_logs enable row level security;
alter table public.medications enable row level security;
alter table public.medication_logs enable row level security;
alter table public.conditions enable row level security;
alter table public.medical_records enable row level security;
alter table public.doctor_notes enable row level security;
alter table public.alerts enable row level security;
alter table public.audit_events enable row level security;

-- Profiles
create policy "profiles_select_self_or_family"
on public.profiles for select to authenticated
using (
  id = auth.uid()
  or public.shares_household_with(id, auth.uid())
);

create policy "profiles_update_self"
on public.profiles for update to authenticated
using (id = auth.uid())
with check (id = auth.uid());

-- Households
create policy "households_select_members"
on public.households for select to authenticated
using (public.is_household_member(id, auth.uid()));

create policy "households_insert_creator"
on public.households for insert to authenticated
with check (created_by = auth.uid());

create policy "households_update_admin"
on public.households for update to authenticated
using (public.is_household_admin(id, auth.uid()))
with check (public.is_household_admin(id, auth.uid()));

create policy "households_delete_admin"
on public.households for delete to authenticated
using (public.is_household_admin(id, auth.uid()));

-- Household members
create policy "household_members_select_same_household"
on public.household_members for select to authenticated
using (public.is_household_member(household_id, auth.uid()));

create policy "household_members_insert_admin_or_creator"
on public.household_members for insert to authenticated
with check (
  public.is_household_admin(household_id, auth.uid())
  or exists (
    select 1 from public.households h
    where h.id = household_id
      and h.created_by = auth.uid()
      and user_id = auth.uid()
  )
);

create policy "household_members_update_admin"
on public.household_members for update to authenticated
using (public.is_household_admin(household_id, auth.uid()))
with check (public.is_household_admin(household_id, auth.uid()));

create policy "household_members_delete_admin_or_self"
on public.household_members for delete to authenticated
using (
  public.is_household_admin(household_id, auth.uid())
  or user_id = auth.uid()
);

-- People
create policy "people_select_authorized"
on public.people for select to authenticated
using (public.can_view_person(id, auth.uid()));

create policy "people_insert_household_member"
on public.people for insert to authenticated
with check (
  created_by = auth.uid()
  and public.is_household_member(household_id, auth.uid())
);

create policy "people_update_owner_or_dependent_manager"
on public.people for update to authenticated
using (public.can_edit_person(id, auth.uid()))
with check (public.can_edit_person(id, auth.uid()));

create policy "people_delete_owner_or_dependent_manager"
on public.people for delete to authenticated
using (public.can_edit_person(id, auth.uid()));

-- Invitations
create policy "invitations_select_admin"
on public.household_invitations for select to authenticated
using (public.is_household_admin(household_id, auth.uid()));

create policy "invitations_insert_admin"
on public.household_invitations for insert to authenticated
with check (
  invited_by = auth.uid()
  and public.is_household_admin(household_id, auth.uid())
);

create policy "invitations_update_admin"
on public.household_invitations for update to authenticated
using (public.is_household_admin(household_id, auth.uid()))
with check (public.is_household_admin(household_id, auth.uid()));

create policy "invitations_delete_admin"
on public.household_invitations for delete to authenticated
using (public.is_household_admin(household_id, auth.uid()));

-- Doctor profiles
create policy "doctor_profiles_select_authorized"
on public.doctor_profiles for select to authenticated
using (
  user_id = auth.uid()
  or exists (
    select 1
    from public.doctor_access_grants g
    where g.doctor_user_id = doctor_profiles.user_id
      and public.can_edit_person(g.person_id, auth.uid())
  )
);

create policy "doctor_profiles_insert_self"
on public.doctor_profiles for insert to authenticated
with check (user_id = auth.uid());

create policy "doctor_profiles_update_self"
on public.doctor_profiles for update to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid());

-- Doctor grants
create policy "doctor_grants_select_doctor_or_owner"
on public.doctor_access_grants for select to authenticated
using (
  doctor_user_id = auth.uid()
  or public.can_edit_person(person_id, auth.uid())
);

create policy "doctor_grants_insert_owner"
on public.doctor_access_grants for insert to authenticated
with check (
  granted_by = auth.uid()
  and public.can_edit_person(person_id, auth.uid())
);

create policy "doctor_grants_update_owner"
on public.doctor_access_grants for update to authenticated
using (public.can_edit_person(person_id, auth.uid()))
with check (public.can_edit_person(person_id, auth.uid()));

create policy "doctor_grants_delete_owner"
on public.doctor_access_grants for delete to authenticated
using (public.can_edit_person(person_id, auth.uid()));

-- Reusable person-bound table policies
create policy "devices_select_authorized"
on public.connected_devices for select to authenticated
using (public.can_view_person(person_id, auth.uid()));

create policy "devices_write_owner"
on public.connected_devices for all to authenticated
using (public.can_edit_person(person_id, auth.uid()))
with check (public.can_edit_person(person_id, auth.uid()));

create policy "snapshots_select_authorized"
on public.daily_health_snapshots for select to authenticated
using (
  public.can_edit_person(person_id, auth.uid())
  or (
    public.can_view_person(person_id, auth.uid())
    and (
      not public.has_active_doctor_grant(person_id, auth.uid(), null)
      or public.has_active_doctor_grant(person_id, auth.uid(), 'metrics')
    )
  )
);

create policy "snapshots_write_owner"
on public.daily_health_snapshots for all to authenticated
using (public.can_edit_person(person_id, auth.uid()))
with check (public.can_edit_person(person_id, auth.uid()));

create policy "measurements_select_authorized"
on public.health_measurements for select to authenticated
using (
  public.can_edit_person(person_id, auth.uid())
  or (
    public.can_view_person(person_id, auth.uid())
    and (
      not public.has_active_doctor_grant(person_id, auth.uid(), null)
      or public.has_active_doctor_grant(person_id, auth.uid(), 'metrics')
    )
  )
);

create policy "measurements_write_owner"
on public.health_measurements for all to authenticated
using (public.can_edit_person(person_id, auth.uid()))
with check (public.can_edit_person(person_id, auth.uid()));

create policy "symptoms_select_authorized"
on public.symptom_logs for select to authenticated
using (
  public.can_edit_person(person_id, auth.uid())
  or (
    public.can_view_person(person_id, auth.uid())
    and (
      not public.has_active_doctor_grant(person_id, auth.uid(), null)
      or public.has_active_doctor_grant(person_id, auth.uid(), 'symptoms')
    )
  )
);

create policy "symptoms_write_owner"
on public.symptom_logs for all to authenticated
using (public.can_edit_person(person_id, auth.uid()))
with check (
  public.can_edit_person(person_id, auth.uid())
  and recorded_by = auth.uid()
);

create policy "medications_select_authorized"
on public.medications for select to authenticated
using (
  public.can_edit_person(person_id, auth.uid())
  or (
    public.can_view_person(person_id, auth.uid())
    and (
      not public.has_active_doctor_grant(person_id, auth.uid(), null)
      or public.has_active_doctor_grant(person_id, auth.uid(), 'medications')
    )
  )
);

create policy "medications_write_owner"
on public.medications for all to authenticated
using (public.can_edit_person(person_id, auth.uid()))
with check (public.can_edit_person(person_id, auth.uid()));

create policy "medication_logs_select_authorized"
on public.medication_logs for select to authenticated
using (
  public.can_edit_person(person_id, auth.uid())
  or (
    public.can_view_person(person_id, auth.uid())
    and (
      not public.has_active_doctor_grant(person_id, auth.uid(), null)
      or public.has_active_doctor_grant(person_id, auth.uid(), 'medications')
    )
  )
);

create policy "medication_logs_write_owner"
on public.medication_logs for all to authenticated
using (public.can_edit_person(person_id, auth.uid()))
with check (
  public.can_edit_person(person_id, auth.uid())
  and recorded_by = auth.uid()
);

create policy "conditions_select_authorized"
on public.conditions for select to authenticated
using (
  public.can_edit_person(person_id, auth.uid())
  or (
    public.can_view_person(person_id, auth.uid())
    and (
      not public.has_active_doctor_grant(person_id, auth.uid(), null)
      or public.has_active_doctor_grant(person_id, auth.uid(), 'conditions')
    )
  )
);

create policy "conditions_write_owner"
on public.conditions for all to authenticated
using (public.can_edit_person(person_id, auth.uid()))
with check (public.can_edit_person(person_id, auth.uid()));

create policy "records_select_authorized"
on public.medical_records for select to authenticated
using (
  public.can_edit_person(person_id, auth.uid())
  or (
    public.can_view_person(person_id, auth.uid())
    and (
      not public.has_active_doctor_grant(person_id, auth.uid(), null)
      or public.has_active_doctor_grant(person_id, auth.uid(), 'records')
    )
  )
);

create policy "records_write_owner"
on public.medical_records for all to authenticated
using (public.can_edit_person(person_id, auth.uid()))
with check (
  public.can_edit_person(person_id, auth.uid())
  and uploaded_by = auth.uid()
);

create policy "doctor_notes_select_authorized"
on public.doctor_notes for select to authenticated
using (
  doctor_user_id = auth.uid()
  or (
    visibility = 'shared_with_patient'
    and public.can_view_person(person_id, auth.uid())
  )
);

create policy "doctor_notes_insert_granted_doctor"
on public.doctor_notes for insert to authenticated
with check (
  doctor_user_id = auth.uid()
  and public.has_active_doctor_grant(person_id, auth.uid(), 'notes')
);

create policy "doctor_notes_update_own"
on public.doctor_notes for update to authenticated
using (doctor_user_id = auth.uid())
with check (doctor_user_id = auth.uid());

create policy "doctor_notes_delete_own"
on public.doctor_notes for delete to authenticated
using (doctor_user_id = auth.uid());

create policy "alerts_select_authorized"
on public.alerts for select to authenticated
using (public.can_view_person(person_id, auth.uid()));

create policy "alerts_write_owner"
on public.alerts for all to authenticated
using (public.can_edit_person(person_id, auth.uid()))
with check (public.can_edit_person(person_id, auth.uid()));

-- No public policies on audit_events: only service-role/trusted backend access.

-- ---------- PRIVATE STORAGE BUCKET ----------

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'medical-records',
  'medical-records',
  false,
  26214400,
  array[
    'application/pdf',
    'image/jpeg',
    'image/png',
    'image/heic',
    'text/plain'
  ]
)
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- Store files as: <person_uuid>/<random_uuid>-<safe_filename>
create policy "medical_records_storage_select"
on storage.objects for select to authenticated
using (
  bucket_id = 'medical-records'
  and public.can_view_person(((storage.foldername(name))[1])::uuid, auth.uid())
);

create policy "medical_records_storage_insert"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'medical-records'
  and public.can_edit_person(((storage.foldername(name))[1])::uuid, auth.uid())
);

create policy "medical_records_storage_update"
on storage.objects for update to authenticated
using (
  bucket_id = 'medical-records'
  and public.can_edit_person(((storage.foldername(name))[1])::uuid, auth.uid())
)
with check (
  bucket_id = 'medical-records'
  and public.can_edit_person(((storage.foldername(name))[1])::uuid, auth.uid())
);

create policy "medical_records_storage_delete"
on storage.objects for delete to authenticated
using (
  bucket_id = 'medical-records'
  and public.can_edit_person(((storage.foldername(name))[1])::uuid, auth.uid())
);

-- ---------- OPTIONAL DEV CHECK ----------
-- After signing in, call:
-- select * from public.create_household_with_self('Dogra Family', 'Adhiraj');
