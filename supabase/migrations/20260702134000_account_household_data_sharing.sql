-- Circle by Swasth — account, household and category sharing enforcement.
-- Final structure:
-- one person = one private account = one health profile = one Apple Health connection
-- with explicit category sharing into a household.

alter table public.household_invitations
  add column if not exists revoked_at timestamptz,
  add column if not exists accepted_by uuid references auth.users(id) on delete set null,
  add column if not exists claim_person_id uuid references public.people(id) on delete set null;

create table if not exists public.person_sharing_preferences (
  person_id uuid primary key references public.people(id) on delete cascade,
  share_summary boolean not null default false,
  share_metrics boolean not null default false,
  share_symptoms boolean not null default false,
  share_medications boolean not null default false,
  share_conditions boolean not null default false,
  share_records boolean not null default false,
  share_alerts boolean not null default false,
  updated_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.dependent_person_managers (
  person_id uuid not null references public.people(id) on delete cascade,
  manager_user_id uuid not null references auth.users(id) on delete cascade,
  granted_by uuid not null references auth.users(id),
  can_edit_profile boolean not null default true,
  can_edit_health_data boolean not null default true,
  revoked_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (person_id, manager_user_id)
);

create table if not exists public.account_deletion_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  status text not null default 'requested' check (status in ('requested', 'processing', 'completed', 'cancelled', 'failed')),
  delete_person_profile boolean not null default false,
  delete_manual_health_data boolean not null default false,
  delete_uploaded_records boolean not null default false,
  delete_chat_history boolean not null default false,
  transfer_dependants_to uuid references auth.users(id) on delete set null,
  requested_at timestamptz not null default now(),
  completed_at timestamptz,
  metadata jsonb not null default '{}'::jsonb
);

create index if not exists dependent_person_managers_manager_idx
  on public.dependent_person_managers(manager_user_id)
  where revoked_at is null;

create index if not exists household_invitations_claim_person_idx
  on public.household_invitations(claim_person_id)
  where claim_person_id is not null;

create or replace trigger person_sharing_preferences_set_updated_at
before update on public.person_sharing_preferences
for each row execute function public.set_updated_at();

create or replace trigger dependent_person_managers_set_updated_at
before update on public.dependent_person_managers
for each row execute function public.set_updated_at();

insert into public.person_sharing_preferences (
  person_id,
  share_summary,
  share_metrics,
  share_symptoms,
  share_medications,
  share_conditions,
  share_records,
  share_alerts,
  updated_by
)
select
  p.id,
  false,
  false,
  false,
  false,
  false,
  false,
  false,
  p.linked_user_id
from public.people p
on conflict (person_id) do nothing;

insert into public.dependent_person_managers(person_id, manager_user_id, granted_by)
select p.id, p.created_by, p.created_by
from public.people p
where p.is_dependent = true
on conflict (person_id, manager_user_id) do nothing;

create or replace function public.is_dependent_manager(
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
    left join public.dependent_person_managers dpm
      on dpm.person_id = p.id
      and dpm.manager_user_id = p_user_id
      and dpm.revoked_at is null
    where p.id = p_person_id
      and p.is_dependent = true
      and (
        dpm.manager_user_id is not null
        or p.created_by = p_user_id
        or public.is_household_admin(p.household_id, p_user_id)
      )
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
      and coalesce(p_user_id, auth.uid()) is not null
      and (
        p.linked_user_id = coalesce(p_user_id, auth.uid())
        or public.is_dependent_manager(p.id, coalesce(p_user_id, auth.uid()))
      )
  );
$$;

create or replace function public.category_is_shared_with_household(
  p_person_id uuid,
  p_scope_key text,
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
    join public.person_sharing_preferences sp on sp.person_id = p.id
    where p.id = p_person_id
      and public.is_household_member(p.household_id, coalesce(p_user_id, auth.uid()))
      and p.linked_user_id is distinct from coalesce(p_user_id, auth.uid())
      and case p_scope_key
        when 'summary' then sp.share_summary
        when 'metrics' then sp.share_metrics
        when 'symptoms' then sp.share_symptoms
        when 'medications' then sp.share_medications
        when 'conditions' then sp.share_conditions
        when 'records' then sp.share_records
        when 'alerts' then sp.share_alerts
        else false
      end
  );
$$;

create or replace function public.can_view_person_category(
  p_person_id uuid,
  p_scope_key text,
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
      and coalesce(p_user_id, auth.uid()) is not null
      and (
        public.can_edit_person(p.id, coalesce(p_user_id, auth.uid()))
        or public.category_is_shared_with_household(p.id, p_scope_key, coalesce(p_user_id, auth.uid()))
        or public.has_active_doctor_grant(p.id, coalesce(p_user_id, auth.uid()), p_scope_key)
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
  select public.can_edit_person(p_person_id, coalesce(p_user_id, auth.uid()))
    or public.can_view_person_category(p_person_id, 'summary', coalesce(p_user_id, auth.uid()))
    or public.can_view_person_category(p_person_id, 'metrics', coalesce(p_user_id, auth.uid()))
    or public.can_view_person_category(p_person_id, 'symptoms', coalesce(p_user_id, auth.uid()))
    or public.can_view_person_category(p_person_id, 'medications', coalesce(p_user_id, auth.uid()))
    or public.can_view_person_category(p_person_id, 'conditions', coalesce(p_user_id, auth.uid()))
    or public.can_view_person_category(p_person_id, 'records', coalesce(p_user_id, auth.uid()))
    or public.can_view_person_category(p_person_id, 'alerts', coalesce(p_user_id, auth.uid()));
$$;

create or replace function public.can_import_apple_health(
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
      and p.linked_user_id = coalesce(p_user_id, auth.uid())
      and p.is_dependent = false
  );
$$;

create or replace function public.can_access_medical_records(
  p_person_id uuid,
  p_user_id uuid default auth.uid()
)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.can_view_person_category(p_person_id, 'records', coalesce(p_user_id, auth.uid()));
$$;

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
    raise exception 'Authentication required' using errcode = '28000';
  end if;

  if btrim(coalesce(p_household_name, '')) = '' or btrim(coalesce(p_person_name, '')) = '' then
    raise exception 'Household and person names are required' using errcode = '22023';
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
    'self', false, false
  )
  returning id into v_person_id;

  insert into public.person_sharing_preferences(person_id, updated_by)
  values (v_person_id, auth.uid())
  on conflict (person_id) do nothing;

  return query select v_household_id, v_person_id;
end;
$$;

create or replace function public.accept_household_invitation(
  p_token uuid,
  p_person_name text default null,
  p_confirm_claim boolean default false
)
returns table (household_id uuid, person_id uuid)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_invitation public.household_invitations%rowtype;
  v_user_email text := lower(coalesce(auth.jwt() ->> 'email', ''));
  v_person_id uuid;
begin
  if auth.uid() is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;

  select *
  into v_invitation
  from public.household_invitations
  where token = p_token
  for update;

  if not found then
    raise exception 'Invitation not found' using errcode = 'P0002';
  end if;
  if v_invitation.accepted_at is not null then
    raise exception 'Invitation has already been used' using errcode = '23505';
  end if;
  if v_invitation.revoked_at is not null then
    raise exception 'Invitation has been revoked' using errcode = '28000';
  end if;
  if v_invitation.expires_at <= now() then
    raise exception 'Invitation has expired' using errcode = '22023';
  end if;
  if v_user_email <> '' and lower(v_invitation.email) <> v_user_email then
    raise exception 'Invitation email does not match this account' using errcode = '28000';
  end if;

  insert into public.household_members(household_id, user_id, role)
  values (v_invitation.household_id, auth.uid(), v_invitation.role)
  on conflict (household_id, user_id) do nothing;

  if v_invitation.claim_person_id is not null then
    if p_confirm_claim is not true then
      raise exception 'Profile claim requires explicit confirmation' using errcode = '22023';
    end if;

    update public.people
    set linked_user_id = auth.uid(),
        is_dependent = false,
        updated_at = now()
    where id = v_invitation.claim_person_id
      and household_id = v_invitation.household_id
      and linked_user_id is null
    returning id into v_person_id;

    if v_person_id is null then
      raise exception 'Profile cannot be claimed' using errcode = '23505';
    end if;
  else
    select id into v_person_id
    from public.people
    where household_id = v_invitation.household_id
      and linked_user_id = auth.uid()
    limit 1;

    if v_person_id is null then
      insert into public.people (
        household_id, linked_user_id, created_by, full_name,
        relationship, is_dependent, share_with_household
      )
      values (
        v_invitation.household_id,
        auth.uid(),
        auth.uid(),
        coalesce(nullif(trim(p_person_name), ''), coalesce(auth.jwt() ->> 'name', 'Family member')),
        'other',
        false,
        false
      )
      returning id into v_person_id;
    end if;
  end if;

  insert into public.person_sharing_preferences(person_id, updated_by)
  values (v_person_id, auth.uid())
  on conflict (person_id) do nothing;

  update public.household_invitations
  set accepted_at = now(),
      accepted_by = auth.uid()
  where id = v_invitation.id;

  return query select v_invitation.household_id, v_person_id;
end;
$$;

create or replace function public.request_account_deletion(
  p_delete_person_profile boolean default false,
  p_delete_manual_health_data boolean default false,
  p_delete_uploaded_records boolean default false,
  p_delete_chat_history boolean default false,
  p_transfer_dependants_to uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_request_id uuid;
begin
  if auth.uid() is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;

  insert into public.account_deletion_requests (
    user_id,
    delete_person_profile,
    delete_manual_health_data,
    delete_uploaded_records,
    delete_chat_history,
    transfer_dependants_to
  )
  values (
    auth.uid(),
    p_delete_person_profile,
    p_delete_manual_health_data,
    p_delete_uploaded_records,
    p_delete_chat_history,
    p_transfer_dependants_to
  )
  returning id into v_request_id;

  update public.doctor_access_grants
  set status = 'revoked',
      revoked_at = now()
  where doctor_user_id = auth.uid()
     or granted_by = auth.uid();

  return v_request_id;
end;
$$;

grant execute on function public.is_dependent_manager(uuid, uuid) to authenticated;
grant execute on function public.category_is_shared_with_household(uuid, text, uuid) to authenticated;
grant execute on function public.can_view_person_category(uuid, text, uuid) to authenticated;
grant execute on function public.can_import_apple_health(uuid, uuid) to authenticated;
grant execute on function public.accept_household_invitation(uuid, text, boolean) to authenticated;
grant execute on function public.request_account_deletion(boolean, boolean, boolean, boolean, uuid) to authenticated;

alter table public.person_sharing_preferences enable row level security;
alter table public.dependent_person_managers enable row level security;
alter table public.account_deletion_requests enable row level security;

drop policy if exists "sharing_preferences_select_authorized" on public.person_sharing_preferences;
create policy "sharing_preferences_select_authorized"
on public.person_sharing_preferences for select to authenticated
using (public.can_view_person(person_id, auth.uid()));

drop policy if exists "sharing_preferences_update_owner" on public.person_sharing_preferences;
create policy "sharing_preferences_update_owner"
on public.person_sharing_preferences for update to authenticated
using (public.can_edit_person(person_id, auth.uid()))
with check (
  public.can_edit_person(person_id, auth.uid())
  and updated_by = auth.uid()
);

drop policy if exists "dependent_managers_select_authorized" on public.dependent_person_managers;
create policy "dependent_managers_select_authorized"
on public.dependent_person_managers for select to authenticated
using (
  manager_user_id = auth.uid()
  or public.can_edit_person(person_id, auth.uid())
);

drop policy if exists "dependent_managers_write_admin" on public.dependent_person_managers;
create policy "dependent_managers_write_admin"
on public.dependent_person_managers for all to authenticated
using (public.is_dependent_manager(person_id, auth.uid()))
with check (
  public.is_dependent_manager(person_id, auth.uid())
  and granted_by = auth.uid()
);

drop policy if exists "account_deletion_requests_select_self" on public.account_deletion_requests;
create policy "account_deletion_requests_select_self"
on public.account_deletion_requests for select to authenticated
using (user_id = auth.uid());

drop policy if exists "account_deletion_requests_insert_self" on public.account_deletion_requests;
create policy "account_deletion_requests_insert_self"
on public.account_deletion_requests for insert to authenticated
with check (user_id = auth.uid());

drop policy if exists "people_select_authorized" on public.people;
create policy "people_select_authorized"
on public.people for select to authenticated
using (public.can_view_person(id, auth.uid()));

drop policy if exists "people_update_owner_or_dependent_manager" on public.people;
create policy "people_update_owner_or_dependent_manager"
on public.people for update to authenticated
using (public.can_edit_person(id, auth.uid()))
with check (public.can_edit_person(id, auth.uid()));

drop policy if exists "devices_select_authorized" on public.connected_devices;
create policy "devices_select_authorized"
on public.connected_devices for select to authenticated
using (public.can_view_person_category(person_id, 'metrics', auth.uid()));

drop policy if exists "devices_write_owner" on public.connected_devices;
create policy "devices_write_owner"
on public.connected_devices for all to authenticated
using (
  public.can_edit_person(person_id, auth.uid())
  and (platform <> 'apple_health' or public.can_import_apple_health(person_id, auth.uid()))
)
with check (
  public.can_edit_person(person_id, auth.uid())
  and (platform <> 'apple_health' or public.can_import_apple_health(person_id, auth.uid()))
);

drop policy if exists "snapshots_select_authorized" on public.daily_health_snapshots;
create policy "snapshots_select_authorized"
on public.daily_health_snapshots for select to authenticated
using (public.can_view_person_category(person_id, 'metrics', auth.uid()));

drop policy if exists "snapshots_write_owner" on public.daily_health_snapshots;
create policy "snapshots_write_owner"
on public.daily_health_snapshots for all to authenticated
using (
  public.can_edit_person(person_id, auth.uid())
  and (primary_source <> 'apple_health' or public.can_import_apple_health(person_id, auth.uid()))
)
with check (
  public.can_edit_person(person_id, auth.uid())
  and (primary_source <> 'apple_health' or public.can_import_apple_health(person_id, auth.uid()))
);

drop policy if exists "measurements_select_authorized" on public.health_measurements;
create policy "measurements_select_authorized"
on public.health_measurements for select to authenticated
using (public.can_view_person_category(person_id, 'metrics', auth.uid()));

drop policy if exists "measurements_write_owner" on public.health_measurements;
create policy "measurements_write_owner"
on public.health_measurements for all to authenticated
using (
  public.can_edit_person(person_id, auth.uid())
  and (source <> 'apple_health' or public.can_import_apple_health(person_id, auth.uid()))
)
with check (
  public.can_edit_person(person_id, auth.uid())
  and (source <> 'apple_health' or public.can_import_apple_health(person_id, auth.uid()))
);

drop policy if exists "symptoms_select_authorized" on public.symptom_logs;
create policy "symptoms_select_authorized"
on public.symptom_logs for select to authenticated
using (public.can_view_person_category(person_id, 'symptoms', auth.uid()));

drop policy if exists "medications_select_authorized" on public.medications;
create policy "medications_select_authorized"
on public.medications for select to authenticated
using (public.can_view_person_category(person_id, 'medications', auth.uid()));

drop policy if exists "medication_logs_select_authorized" on public.medication_logs;
create policy "medication_logs_select_authorized"
on public.medication_logs for select to authenticated
using (public.can_view_person_category(person_id, 'medications', auth.uid()));

drop policy if exists "conditions_select_authorized" on public.conditions;
create policy "conditions_select_authorized"
on public.conditions for select to authenticated
using (public.can_view_person_category(person_id, 'conditions', auth.uid()));

drop policy if exists "records_select_authorized" on public.medical_records;
create policy "records_select_authorized"
on public.medical_records for select to authenticated
using (
  coalesce(deleted_at is null, true)
  and public.can_view_person_category(person_id, 'records', auth.uid())
);

drop policy if exists "alerts_select_authorized" on public.alerts;
create policy "alerts_select_authorized"
on public.alerts for select to authenticated
using (public.can_view_person_category(person_id, 'alerts', auth.uid()));

drop policy if exists "doctor_notes_select_authorized" on public.doctor_notes;
create policy "doctor_notes_select_authorized"
on public.doctor_notes for select to authenticated
using (
  doctor_user_id = auth.uid()
  or (
    visibility = 'shared_with_patient'
    and public.can_edit_person(person_id, auth.uid())
  )
);

drop policy if exists "medical_records_storage_select" on storage.objects;
create policy "medical_records_storage_select"
on storage.objects for select to authenticated
using (
  bucket_id = 'medical-records'
  and public.can_view_person_category(((storage.foldername(name))[1])::uuid, 'records', auth.uid())
);
