# Provision accounts

Create eight Auth users in Supabase Authentication → Users (two Master Admins and six Team Leads). Disable public sign-up. Do not commit passwords.

Create teams, then matching profiles using the Auth UUIDs:

```sql
insert into public.teams(name,team_code) values ('Team 1','TEAM-01'),('Team 2','TEAM-02'),('Team 3','TEAM-03'),('Team 4','TEAM-04'),('Team 5','TEAM-05'),('Team 6','TEAM-06');
-- Insert Jason and Samuel as role='master_admin' with team_id=NULL.
-- Insert each Team Lead as role='team_lead' with their assigned team_id.
```
