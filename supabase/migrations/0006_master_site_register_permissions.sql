-- Master Admin site registration and team assignment privileges.
-- Row Level Security remains the authority for which rows users may access.
grant usage on schema public to authenticated;
grant select, insert, update on table public.sites to authenticated;
grant select, insert, update on table public.teams to authenticated;
grant select on table public.profiles to authenticated;
