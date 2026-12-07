-- Ensure requirement seeding has a valid profile actor when sites are imported
-- from the Supabase SQL Editor, where auth.uid() is NULL.
create or replace function public.seed_site_requirements()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  requirement_actor uuid;
begin
  requirement_actor := coalesce(
    new.created_by,
    auth.uid(),
    (
      select p.id
      from public.profiles p
      where p.role = 'master_admin'
        and p.active = true
      order by p.created_at asc
      limit 1
    )
  );

  if requirement_actor is null then
    raise exception 'Cannot seed site requirements: no active Master Admin profile exists. Create or activate a Master Admin profile, then retry the site import.';
  end if;

  insert into public.site_requirements(
    site_id,
    requirement_code,
    requirement_label,
    category,
    applicability,
    updated_by
  )
  select
    new.id,
    c.requirement_code,
    c.requirement_label,
    c.category,
    'pending',
    requirement_actor
  from public.survey_requirement_catalog c
  where c.active
  on conflict(site_id, requirement_code) do nothing;

  return new;
end;
$$;
