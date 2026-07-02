-- Circle by Swasth — private medical-record ingestion and RAG foundation.
-- Apply after the base schema in supabase_schema.sql.

create extension if not exists vector with schema public;

do $$ begin
  create type public.medical_record_ingestion_status as enum (
    'uploaded',
    'queued',
    'extracting',
    'chunking',
    'embedding',
    'ready',
    'failed',
    'deleting'
  );
exception when duplicate_object then null;
end $$;

do $$ begin
  create type public.medical_record_ingestion_job_status as enum (
    'queued',
    'running',
    'completed',
    'failed',
    'cancelled'
  );
exception when duplicate_object then null;
end $$;

alter table public.medical_records
  add column if not exists ingestion_status public.medical_record_ingestion_status not null default 'uploaded',
  add column if not exists ingestion_progress smallint not null default 0 check (ingestion_progress between 0 and 100),
  add column if not exists ingestion_error_code text,
  add column if not exists ingestion_error_message text,
  add column if not exists checksum_sha256 text,
  add column if not exists page_count integer check (page_count is null or page_count >= 0),
  add column if not exists extracted_character_count integer check (extracted_character_count is null or extracted_character_count >= 0),
  add column if not exists extraction_method text,
  add column if not exists extraction_version text,
  add column if not exists embedding_model text,
  add column if not exists indexed_at timestamptz,
  add column if not exists processing_started_at timestamptz,
  add column if not exists processing_completed_at timestamptz,
  add column if not exists deleted_at timestamptz;

alter table public.people
  add column if not exists share_records_with_household boolean not null default false;

create index if not exists medical_records_person_date_idx
  on public.medical_records(person_id, recorded_on desc nulls last, created_at desc)
  where deleted_at is null;

create index if not exists medical_records_ingestion_status_idx
  on public.medical_records(ingestion_status)
  where deleted_at is null;

create table if not exists public.medical_record_pages (
  id uuid primary key default gen_random_uuid(),
  record_id uuid not null references public.medical_records(id) on delete cascade,
  person_id uuid not null references public.people(id) on delete cascade,
  page_number integer not null check (page_number > 0),
  extracted_text text not null default '',
  extraction_confidence numeric,
  extraction_method text not null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(record_id, page_number)
);

create table if not exists public.medical_record_chunks (
  id uuid primary key default gen_random_uuid(),
  record_id uuid not null references public.medical_records(id) on delete cascade,
  person_id uuid not null references public.people(id) on delete cascade,
  page_start integer not null check (page_start > 0),
  page_end integer not null check (page_end >= page_start),
  chunk_index integer not null check (chunk_index >= 0),
  section_title text,
  content text not null check (length(btrim(content)) > 0),
  token_count integer check (token_count is null or token_count > 0),
  content_hash text not null,
  metadata jsonb not null default '{}'::jsonb,
  embedding vector(1536),
  search_vector tsvector generated always as (
    setweight(to_tsvector('simple', coalesce(section_title, '')), 'A') ||
    setweight(to_tsvector('simple', content), 'B')
  ) stored,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(record_id, chunk_index),
  unique(record_id, content_hash)
);

create table if not exists public.medical_record_ingestion_jobs (
  id uuid primary key default gen_random_uuid(),
  record_id uuid not null references public.medical_records(id) on delete cascade,
  requested_by uuid not null references auth.users(id) on delete cascade,
  status public.medical_record_ingestion_job_status not null default 'queued',
  attempt_count integer not null default 0 check (attempt_count >= 0),
  maximum_attempts integer not null default 3 check (maximum_attempts > 0),
  locked_at timestamptz,
  started_at timestamptz,
  completed_at timestamptz,
  next_attempt_at timestamptz not null default now(),
  error_code text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index if not exists ingestion_jobs_one_active_per_record_idx
  on public.medical_record_ingestion_jobs(record_id)
  where status in ('queued', 'running');

create index if not exists medical_record_pages_person_idx
  on public.medical_record_pages(person_id);

create index if not exists medical_record_pages_record_idx
  on public.medical_record_pages(record_id);

create index if not exists medical_record_chunks_person_idx
  on public.medical_record_chunks(person_id);

create index if not exists medical_record_chunks_record_idx
  on public.medical_record_chunks(record_id);

create index if not exists medical_record_chunks_search_idx
  on public.medical_record_chunks using gin(search_vector);

create index if not exists medical_record_chunks_embedding_idx
  on public.medical_record_chunks
  using ivfflat (embedding vector_cosine_ops)
  with (lists = 100)
  where embedding is not null;

create index if not exists ingestion_jobs_due_idx
  on public.medical_record_ingestion_jobs(status, next_attempt_at, locked_at);

create or replace trigger medical_record_pages_set_updated_at
before update on public.medical_record_pages
for each row execute function public.set_updated_at();

create or replace trigger medical_record_chunks_set_updated_at
before update on public.medical_record_chunks
for each row execute function public.set_updated_at();

create or replace trigger medical_record_ingestion_jobs_set_updated_at
before update on public.medical_record_ingestion_jobs
for each row execute function public.set_updated_at();

-- Strict records-access helper. Household membership alone is not enough for doctors,
-- and doctors require an active non-expired records-scoped grant.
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
  select exists (
    select 1
    from public.people p
    where p.id = p_person_id
      and coalesce(p_user_id, auth.uid()) is not null
      and (
        public.can_edit_person(p.id, coalesce(p_user_id, auth.uid()))
        or (
          p.share_records_with_household = true
          and public.is_household_member(p.household_id, coalesce(p_user_id, auth.uid()))
        )
        or public.has_active_doctor_grant(p.id, coalesce(p_user_id, auth.uid()), 'records')
      )
  );
$$;

alter table public.medical_record_pages enable row level security;
alter table public.medical_record_chunks enable row level security;
alter table public.medical_record_ingestion_jobs enable row level security;

drop policy if exists "records_select_authorized" on public.medical_records;
create policy "records_select_authorized"
on public.medical_records for select to authenticated
using (
  deleted_at is null
  and public.can_access_medical_records(person_id, auth.uid())
);

drop policy if exists "records_write_owner" on public.medical_records;
create policy "records_write_owner"
on public.medical_records for all to authenticated
using (public.can_edit_person(person_id, auth.uid()))
with check (
  public.can_edit_person(person_id, auth.uid())
  and uploaded_by = auth.uid()
);

drop policy if exists "medical_record_pages_no_client_select" on public.medical_record_pages;
create policy "medical_record_pages_service_only"
on public.medical_record_pages for all to service_role
using (true)
with check (true);

drop policy if exists "medical_record_chunks_no_client_select" on public.medical_record_chunks;
create policy "medical_record_chunks_service_only"
on public.medical_record_chunks for all to service_role
using (true)
with check (true);

drop policy if exists "medical_record_jobs_select_owner" on public.medical_record_ingestion_jobs;
create policy "medical_record_jobs_select_owner"
on public.medical_record_ingestion_jobs for select to authenticated
using (
  exists (
    select 1 from public.medical_records r
    where r.id = record_id
      and public.can_edit_person(r.person_id, auth.uid())
  )
);

drop policy if exists "medical_record_jobs_service_only" on public.medical_record_ingestion_jobs;
create policy "medical_record_jobs_service_only"
on public.medical_record_ingestion_jobs for all to service_role
using (true)
with check (true);

drop policy if exists "medical_records_storage_select" on storage.objects;
create policy "medical_records_storage_select"
on storage.objects for select to authenticated
using (
  bucket_id = 'medical-records'
  and public.can_access_medical_records(((storage.foldername(name))[1])::uuid, auth.uid())
);

drop policy if exists "medical_records_storage_insert" on storage.objects;
create policy "medical_records_storage_insert"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'medical-records'
  and public.can_edit_person(((storage.foldername(name))[1])::uuid, auth.uid())
);

drop policy if exists "medical_records_storage_update" on storage.objects;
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

drop policy if exists "medical_records_storage_delete" on storage.objects;
create policy "medical_records_storage_delete"
on storage.objects for delete to authenticated
using (
  bucket_id = 'medical-records'
  and public.can_edit_person(((storage.foldername(name))[1])::uuid, auth.uid())
);

create or replace function public.match_medical_record_chunks(
  p_person_id uuid,
  p_query_embedding vector(1536),
  p_query_text text default null,
  p_record_ids uuid[] default null,
  p_match_count integer default 8,
  p_min_similarity numeric default 0.20
)
returns table (
  source_id text,
  chunk_id uuid,
  record_id uuid,
  record_title text,
  document_date date,
  document_type text,
  page_start integer,
  page_end integer,
  content text,
  similarity numeric,
  fts_rank numeric
)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_user uuid := auth.uid();
  v_limit integer := least(greatest(coalesce(p_match_count, 8), 1), 20);
begin
  if v_user is null then
    raise exception 'authentication required' using errcode = '28000';
  end if;

  if p_person_id is null then
    raise exception 'person_id is required' using errcode = '22023';
  end if;

  if not public.can_access_medical_records(p_person_id, v_user) then
    raise exception 'not authorised for records' using errcode = '42501';
  end if;

  if p_record_ids is not null and exists (
    select 1
    from unnest(p_record_ids) supplied(record_id)
    left join public.medical_records r
      on r.id = supplied.record_id
      and r.person_id = p_person_id
      and r.deleted_at is null
    where r.id is null
  ) then
    raise exception 'record_id is not authorised for person' using errcode = '42501';
  end if;

  return query
  with candidates as (
    select
      c.id as chunk_id,
      c.record_id,
      r.title as record_title,
      r.recorded_on as document_date,
      r.kind::text as document_type,
      c.page_start,
      c.page_end,
      c.content,
      (1 - (c.embedding <=> p_query_embedding))::numeric as similarity,
      case
        when p_query_text is null or btrim(p_query_text) = '' then 0::numeric
        else ts_rank_cd(c.search_vector, plainto_tsquery('simple', p_query_text))::numeric
      end as fts_rank
    from public.medical_record_chunks c
    join public.medical_records r on r.id = c.record_id
    where c.person_id = p_person_id
      and r.deleted_at is null
      and r.ingestion_status = 'ready'
      and c.embedding is not null
      and (p_record_ids is null or c.record_id = any(p_record_ids))
      and public.can_access_medical_records(r.person_id, v_user)
  )
  select
    ('S' || row_number() over (order by (similarity + least(fts_rank, 1)) desc, document_date desc nulls last))::text as source_id,
    chunk_id,
    record_id,
    record_title,
    document_date,
    document_type,
    page_start,
    page_end,
    content,
    similarity,
    fts_rank
  from candidates
  where similarity >= coalesce(p_min_similarity, 0.20)
     or fts_rank > 0
  order by (similarity + least(fts_rank, 1)) desc, document_date desc nulls last
  limit v_limit;
end;
$$;

revoke all on function public.match_medical_record_chunks(uuid, vector, text, uuid[], integer, numeric) from public;
grant execute on function public.match_medical_record_chunks(uuid, vector, text, uuid[], integer, numeric) to authenticated;
grant execute on function public.match_medical_record_chunks(uuid, vector, text, uuid[], integer, numeric) to service_role;

-- Queue a job after creating a metadata row. Edge Functions still perform the
-- actual authenticated claim before processing.
create or replace function public.queue_medical_record_ingestion()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.medical_record_ingestion_jobs(record_id, requested_by, status)
  values (new.id, new.uploaded_by, 'queued')
  on conflict do nothing;

  return new;
end;
$$;

drop trigger if exists medical_records_queue_ingestion on public.medical_records;
create trigger medical_records_queue_ingestion
after insert on public.medical_records
for each row execute function public.queue_medical_record_ingestion();
