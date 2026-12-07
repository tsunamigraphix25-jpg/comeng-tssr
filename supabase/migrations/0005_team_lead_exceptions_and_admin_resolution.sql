create table public.site_requirement_exceptions (
 id uuid primary key default gen_random_uuid(),
 site_id uuid not null references public.sites(id) on delete cascade,
 requirement_code text not null,
 requirement_label text not null,
 scope_kind text not null default 'requirement' check(scope_kind in ('requirement','field','evidence','drawing')),
 item_key text,
 reason text not null check(length(trim(reason)) >= 8),
 status text not null default 'pending' check(status in ('pending','approved','rejected','needs_info')),
 requested_by uuid not null references public.profiles(id),
 reviewed_by uuid references public.profiles(id),
 reviewer_note text,
 created_at timestamptz not null default now(),
 reviewed_at timestamptz
);
create index site_requirement_exceptions_site_status_idx on public.site_requirement_exceptions(site_id,status,created_at desc);
alter table public.site_requirement_exceptions enable row level security;
create policy exception_read on public.site_requirement_exceptions for select to authenticated
 using(public.can_access_site(site_id));
create policy exception_team_insert on public.site_requirement_exceptions for insert to authenticated
 with check(not public.is_master_admin() and requested_by=auth.uid() and status='pending' and reviewed_by is null and public.can_access_site(site_id)
 and exists(select 1 from public.sites s where s.id=site_id and s.assigned_team_id=public.current_team_id() and s.deleted_at is null));
create policy exception_admin_update on public.site_requirement_exceptions for update to authenticated
 using(public.is_master_admin()) with check(public.is_master_admin());

create or replace function public.resolve_site_requirement_exception(
 p_exception_id uuid, p_decision text, p_reviewer_note text default null
) returns void language plpgsql security definer set search_path=public as $$
declare e public.site_requirement_exceptions%rowtype;
begin
 if not public.is_master_admin() then raise exception 'Only a Master Admin can resolve an exception'; end if;
 if p_decision not in ('approved','rejected','needs_info') then raise exception 'Invalid decision'; end if;
 select * into e from public.site_requirement_exceptions where id=p_exception_id for update;
 if not found then raise exception 'Exception request not found'; end if;
 if e.status <> 'pending' and e.status <> 'needs_info' then raise exception 'This request has already been resolved'; end if;
 update public.site_requirement_exceptions
 set status=p_decision, reviewed_by=auth.uid(), reviewer_note=nullif(trim(p_reviewer_note),''), reviewed_at=now()
 where id=p_exception_id;
 if p_decision='approved' and e.scope_kind='requirement' then
   update public.site_requirements set applicability='not_applicable', master_note='Approved Team Lead exception: '||e.reason, updated_by=auth.uid(), updated_at=now()
   where site_id=e.site_id and requirement_code=e.requirement_code;
 end if;
 insert into public.audit_events(site_id,actor_id,event_type,details)
 values(e.site_id,auth.uid(),'requirement_exception_'||p_decision,jsonb_build_object('exception_id',e.id,'requirement_code',e.requirement_code,'scope_kind',e.scope_kind,'item_key',e.item_key,'reason',e.reason,'reviewer_note',p_reviewer_note));
end;
$$;
grant execute on function public.resolve_site_requirement_exception(uuid,text,text) to authenticated;

create or replace function public.log_requirement_exception_request() returns trigger
language plpgsql security definer set search_path=public as $$
begin
 insert into public.audit_events(site_id,actor_id,event_type,details)
 values(new.site_id,new.requested_by,'requirement_exception_requested',jsonb_build_object('exception_id',new.id,'requirement_code',new.requirement_code,'scope_kind',new.scope_kind,'item_key',new.item_key,'reason',new.reason));
 return new;
end;
$$;
create trigger log_requirement_exception_after_insert after insert on public.site_requirement_exceptions
for each row execute function public.log_requirement_exception_request();
