-- Communications Centre: Master announcements, Team Lead acknowledgements and monthly archive
create table public.team_communications (
  id uuid primary key default gen_random_uuid(),
  subject text not null check (length(trim(subject)) between 3 and 160),
  body text not null check (length(trim(body)) between 1 and 10000),
  recipient_team_id uuid references public.teams(id) on delete set null,
  created_by uuid not null references public.profiles(id),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '3 days'),
  check (expires_at > created_at)
);

create index team_communications_expiry_idx on public.team_communications(expires_at);
create index team_communications_recipient_idx on public.team_communications(recipient_team_id, created_at desc);

create table public.team_communication_receipts (
  id uuid primary key default gen_random_uuid(),
  communication_id uuid not null references public.team_communications(id) on delete cascade,
  profile_id uuid not null references public.profiles(id) on delete cascade,
  read_at timestamptz,
  acknowledged_at timestamptz,
  unique (communication_id, profile_id)
);
create index team_communication_receipts_profile_idx on public.team_communication_receipts(profile_id, communication_id);

-- Immutable monthly archive records are retained after the live message is deleted.
create table public.team_communication_archive (
  id uuid primary key default gen_random_uuid(),
  communication_id uuid not null unique,
  subject text not null,
  body text not null,
  recipient_team_id uuid,
  recipient_team_name text,
  created_by uuid references public.profiles(id) on delete set null,
  sender_name text not null,
  sent_at timestamptz not null,
  expires_at timestamptz not null,
  archived_at timestamptz not null default now(),
  month_key date not null,
  recipient_count integer not null default 0,
  read_count integer not null default 0,
  acknowledged_count integer not null default 0
);
create index team_communication_archive_month_idx on public.team_communication_archive(month_key desc, sent_at desc);

alter table public.team_communications enable row level security;
alter table public.team_communication_receipts enable row level security;
alter table public.team_communication_archive enable row level security;

create policy communication_read on public.team_communications
for select to authenticated
using (
  public.is_master_admin()
  or (recipient_team_id is null and public.current_app_role() = 'team_lead')
  or recipient_team_id = public.current_team_id()
);
create policy communication_master_insert on public.team_communications
for insert to authenticated
with check (
  public.is_master_admin()
  and created_by = auth.uid()
  and expires_at > created_at
  and expires_at <= created_at + interval '3 days' + interval '1 minute'
);

create policy communication_receipt_read on public.team_communication_receipts
for select to authenticated
using (public.is_master_admin() or profile_id = auth.uid());
create policy communication_receipt_insert on public.team_communication_receipts
for insert to authenticated
with check (
  profile_id = auth.uid()
  and public.current_app_role() = 'team_lead'
  and exists (
    select 1 from public.team_communications c
    where c.id = communication_id
      and c.expires_at > now()
      and (c.recipient_team_id is null or c.recipient_team_id = public.current_team_id())
  )
);
create policy communication_receipt_update on public.team_communication_receipts
for update to authenticated
using (profile_id = auth.uid() and public.current_app_role() = 'team_lead')
with check (profile_id = auth.uid() and public.current_app_role() = 'team_lead');

create policy communication_archive_master_read on public.team_communication_archive
for select to authenticated using (public.is_master_admin());

-- Archive then remove expired live messages and their receipt rows.
create or replace function public.archive_expired_team_communications()
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare archived_rows integer;
begin
  insert into public.team_communication_archive (
    communication_id, subject, body, recipient_team_id, recipient_team_name,
    created_by, sender_name, sent_at, expires_at, month_key,
    recipient_count, read_count, acknowledged_count
  )
  select
    c.id, c.subject, c.body, c.recipient_team_id, t.name,
    c.created_by, coalesce(p.full_name, 'Former Master Admin'),
    c.created_at, c.expires_at,
    date_trunc('month', c.created_at)::date,
    count(distinct tl.id)::integer,
    count(distinct r.profile_id) filter (where r.read_at is not null)::integer,
    count(distinct r.profile_id) filter (where r.acknowledged_at is not null)::integer
  from public.team_communications c
  left join public.teams t on t.id = c.recipient_team_id
  left join public.profiles p on p.id = c.created_by
  left join public.profiles tl on tl.role = 'team_lead' and tl.active = true
    and (c.recipient_team_id is null or tl.team_id = c.recipient_team_id)
  left join public.team_communication_receipts r on r.communication_id = c.id
    and r.profile_id = tl.id
  where c.expires_at <= now()
  group by c.id, t.name, p.full_name
  on conflict (communication_id) do nothing;

  get diagnostics archived_rows = row_count;

  delete from public.team_communications where expires_at <= now();
  return archived_rows;
end;
$$;

revoke all on function public.archive_expired_team_communications() from public, anon, authenticated;
