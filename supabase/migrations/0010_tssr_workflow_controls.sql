-- TSSR workflow controls: Team Leads may edit drafts/returned surveys, submit once,
-- and are locked out while a Master Admin reviews the submission.
drop policy if exists survey_update_team on public.surveys;
create policy survey_update_team on public.surveys
for update to authenticated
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

drop policy if exists survey_insert_team on public.surveys;
create policy survey_insert_team on public.surveys
for insert to authenticated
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

drop policy if exists survey_admin_review on public.surveys;
create policy survey_admin_review on public.surveys
for all to authenticated
using (public.is_master_admin())
with check (
  public.is_master_admin()
  and status in ('draft','submitted','returned','accepted')
);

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

create or replace function public.audit_tssr_survey()
returns trigger
language plpgsql
security definer
set search_path=public
as $$
begin
  if tg_op='INSERT' then
    insert into public.audit_events(site_id,actor_id,event_type,details)
    values(new.site_id,auth.uid(),'tssr_survey_created',jsonb_build_object('survey_id',new.id,'status',new.status));
    return new;
  end if;
  if old.status is distinct from new.status then
    insert into public.audit_events(site_id,actor_id,event_type,details)
    values(new.site_id,auth.uid(),'tssr_survey_status_changed',
      jsonb_build_object('survey_id',new.id,'from',old.status,'to',new.status,'return_reason',new.return_reason));
  elsif old.data is distinct from new.data then
    insert into public.audit_events(site_id,actor_id,event_type,details)
    values(new.site_id,auth.uid(),'tssr_survey_data_updated',jsonb_build_object('survey_id',new.id));
  end if;
  return new;
end;
$$;

drop trigger if exists audit_tssr_survey_after_write on public.surveys;
create trigger audit_tssr_survey_after_write
after insert or update on public.surveys
for each row execute function public.audit_tssr_survey();
