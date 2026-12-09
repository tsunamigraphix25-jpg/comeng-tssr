-- MANUAL LIVE-DATABASE SETUP FOR TODAY'S TSSR FIELD TEST
-- Run once in Supabase SQL Editor for the production project.
-- This is intentionally a manual script, not a migration: the remote migration
-- history for this project has not been reconciled.

begin;

-- Table privileges. RLS below remains responsible for row-level access.
grant usage on schema public to authenticated;
grant select, insert, update on public.surveys to authenticated;
grant select, insert on public.evidence_files to authenticated;
grant select, insert on public.audit_events to authenticated;
grant insert on public.site_reviews to authenticated;
grant update on public.sites to authenticated;
grant select, insert, update on public.site_requirement_exceptions to authenticated;
grant execute on function public.resolve_site_requirement_exception(uuid,text,text) to authenticated;

-- Master Admin can read and review every survey.
drop policy if exists survey_admin_read on public.surveys;
create policy survey_admin_read
on public.surveys for select to authenticated
using (public.is_master_admin());

drop policy if exists survey_admin_update on public.surveys;
create policy survey_admin_update
on public.surveys for update to authenticated
using (public.is_master_admin())
with check (
  public.is_master_admin()
  and status in ('draft','submitted','returned','accepted')
);

-- Team Leads can create drafts and edit only drafts/returned surveys
-- belonging to their currently assigned, active site.
drop policy if exists survey_insert_team on public.surveys;
create policy survey_insert_team
on public.surveys for insert to authenticated
with check (
  not public.is_master_admin()
  and public.can_access_site(site_id)
  and status='draft'
  and (surveyed_by is null or surveyed_by=auth.uid())
  and exists (
    select 1 from public.sites s
    where s.id=site_id
      and s.assigned_team_id=public.current_team_id()
      and s.deleted_at is null
  )
);

drop policy if exists survey_update_team on public.surveys;
create policy survey_update_team
on public.surveys for update to authenticated
using (
  not public.is_master_admin()
  and public.can_access_site(site_id)
  and status in ('draft','returned')
  and exists (
    select 1 from public.sites s
    where s.id=site_id
      and s.assigned_team_id=public.current_team_id()
      and s.deleted_at is null
  )
)
with check (
  not public.is_master_admin()
  and public.can_access_site(site_id)
  and status in ('draft','returned','submitted')
  and exists (
    select 1 from public.sites s
    where s.id=site_id
      and s.assigned_team_id=public.current_team_id()
      and s.deleted_at is null
  )
);

-- Keep evidence metadata readable only for users who can access the site.
drop policy if exists evidence_read on public.evidence_files;
create policy evidence_read
on public.evidence_files for select to authenticated
using (public.can_access_site(site_id));

drop policy if exists evidence_insert_team on public.evidence_files;
create policy evidence_insert_team
on public.evidence_files for insert to authenticated
with check (
  public.can_access_site(site_id)
  and uploaded_by=auth.uid()
  and not public.is_master_admin()
);

-- Team Leads can see exceptions only for sites assigned to their team.
drop policy if exists exception_read on public.site_requirement_exceptions;
create policy exception_read
on public.site_requirement_exceptions for select to authenticated
using (public.can_access_site(site_id));

-- Team Leads can request exceptions only for their own assigned, active sites.
drop policy if exists exception_team_insert on public.site_requirement_exceptions;
create policy exception_team_insert
on public.site_requirement_exceptions for insert to authenticated
with check (
  not public.is_master_admin()
  and requested_by=auth.uid()
  and status='pending'
  and reviewed_by is null
  and public.can_access_site(site_id)
  and exists (
    select 1 from public.sites s
    where s.id=site_id
      and s.assigned_team_id=public.current_team_id()
      and s.deleted_at is null
  )
);

-- Only Master Admins may directly update exception rows.
drop policy if exists exception_admin_update on public.site_requirement_exceptions;
create policy exception_admin_update
on public.site_requirement_exceptions for update to authenticated
using (public.is_master_admin())
with check (public.is_master_admin());

-- Site-level audit log access and inserts by the signed-in actor.
drop policy if exists audit_read on public.audit_events;
create policy audit_read
on public.audit_events for select to authenticated
using (
  (site_id is null and public.is_master_admin())
  or (site_id is not null and public.can_access_site(site_id))
);

drop policy if exists audit_insert on public.audit_events;
create policy audit_insert
on public.audit_events for insert to authenticated
with check (actor_id=auth.uid());

-- Keep the site register status aligned with survey workflow status.
create or replace function public.sync_tssr_site_status()
returns trigger
language plpgsql
security definer
set search_path=public
as $$
begin
  if new.status='submitted' then
    update public.sites set status='submitted',updated_at=now() where id=new.site_id;
  elsif new.status='returned' then
    update public.sites set status='returned_for_correction',updated_at=now() where id=new.site_id;
  elsif new.status='accepted' then
    update public.sites set status='validated',updated_at=now() where id=new.site_id;
  elsif new.status='draft' then
    update public.sites set status='in_progress',updated_at=now()
    where id=new.site_id and status in ('assigned','in_progress','returned_for_correction');
  end if;
  return new;
end;
$$;

drop trigger if exists sync_tssr_site_status_after_write on public.surveys;
create trigger sync_tssr_site_status_after_write
after insert or update of status on public.surveys
for each row execute function public.sync_tssr_site_status();

-- Record survey creation, edits and workflow transitions.
create or replace function public.audit_tssr_survey()
returns trigger
language plpgsql
security definer
set search_path=public
as $$
begin
  if tg_op='INSERT' then
    insert into public.audit_events(site_id,actor_id,event_type,details)
    values(new.site_id,auth.uid(),'tssr_survey_created',
      jsonb_build_object('survey_id',new.id,'status',new.status));
    return new;
  end if;
  if old.status is distinct from new.status then
    insert into public.audit_events(site_id,actor_id,event_type,details)
    values(new.site_id,auth.uid(),'tssr_survey_status_changed',
      jsonb_build_object('survey_id',new.id,'from',old.status,'to',new.status,
        'return_reason',new.return_reason));
  elsif old.data is distinct from new.data then
    insert into public.audit_events(site_id,actor_id,event_type,details)
    values(new.site_id,auth.uid(),'tssr_survey_data_updated',
      jsonb_build_object('survey_id',new.id));
  end if;
  return new;
end;
$$;

drop trigger if exists audit_tssr_survey_after_write on public.surveys;
create trigger audit_tssr_survey_after_write
after insert or update on public.surveys
for each row execute function public.audit_tssr_survey();

-- Ensure the private evidence bucket exists with the app's 5 MB limit.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('site-evidence','site-evidence',false,5242880,
  array['image/jpeg','image/png','image/webp','application/pdf'])
on conflict (id) do update
set public=false, file_size_limit=5242880,
    allowed_mime_types=array['image/jpeg','image/png','image/webp','application/pdf'];

drop policy if exists evidence_storage_read on storage.objects;
create policy evidence_storage_read
on storage.objects for select to authenticated
using (
  bucket_id='site-evidence'
  and public.can_access_site(((storage.foldername(name))[1])::uuid)
);

drop policy if exists evidence_storage_insert on storage.objects;
create policy evidence_storage_insert
on storage.objects for insert to authenticated
with check (
  bucket_id='site-evidence'
  and not public.is_master_admin()
  and public.can_access_site(((storage.foldername(name))[1])::uuid)
);

commit;
