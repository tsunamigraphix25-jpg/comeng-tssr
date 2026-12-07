alter table public.sites
 add column if not exists supervisor_reference text,
 add column if not exists task_type text;

grant select, insert, update on public.teams to authenticated;
grant select on public.profiles to authenticated;
grant select, insert, update on public.sites to authenticated;

insert into public.sites(site_code,site_name,province,district,supervisor_reference,task_type,status)
values
('ZM0031','KAMAILA','Central','Chisamba','Alvin','Survey','assigned'),
('ZM0122','Mukuyu Farms','Central','Chisamba','Alvin','Survey','assigned'),
('ZM0225','CHABA','Northern','Chilubi','Efford','Survey','assigned'),
('ZM0844','CHISHIMBA FALLS','Northern','Kasama','Innocent','Survey','assigned'),
('ZM0878','LANDLESS CORNER','Central','Chibombo','Alvin','Survey','assigned'),
('ZM3712','Shikatenda','Central','Shibuyunji','Hans','Survey','assigned'),
('ZM3753','Chibombo Chiyuni','Central','Chibombo','Hans','Survey','assigned'),
('ZM3973','NSOMBO','Northern','Luwingu','Efford','Survey','assigned'),
('ZM6006','Kalola','Central','Chibombo','Hans','Survey','assigned'),
('ZM6026','Chikonkomene Railway Station','Central','Chisamba','Alvin','Survey','assigned'),
('ZM6027','Chikonkomene','Central','Chisamba','Alvin','Survey','assigned'),
('ZM6056','Kasaba Mission','Northern','Samfya','Efford','Survey','assigned'),
('ZM6168','NSUMBU_1','Northern','Luwingu','Efford','Survey','assigned'),
('ZM6173','ZAIN_ZM0202_2','Northern','Nsama','Innocent','Survey','assigned'),
('ZM6338','Nsama','Northern','Nsama','Innocent','Survey','assigned'),
('ZM6339','Chishela','Northern','Nsama','Innocent','Survey','assigned'),
('ZM6340','Kampinda','Northern','Nsama','Innocent','Survey','assigned'),
('ZM6596','KASAMA FARM INST (FARM INSTITUTE)','Northern','Kasama','Innocent','Survey','assigned'),
('ZM0679','CHIPEMBI','Central','Chisamba','Alvin','Survey','assigned'),
('ZM0435','Zambeef Chisamba','Central','Chibombo','Alvin','Survey','assigned')
on conflict(site_code) do update set
 site_name=excluded.site_name,
 province=excluded.province,
 district=excluded.district,
 supervisor_reference=excluded.supervisor_reference,
 task_type=excluded.task_type;

