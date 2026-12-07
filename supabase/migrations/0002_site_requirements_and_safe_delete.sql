alter type public.applicability add value if not exists 'pending' before 'required';
alter table public.site_requirements alter column applicability set default 'pending';
update public.site_requirements set applicability='pending' where applicability='required';

create table public.survey_requirement_catalog(
 requirement_code text primary key,
 requirement_label text not null,
 category text not null,
 description text,
 display_order integer not null default 0,
 active boolean not null default true
);
alter table public.survey_requirement_catalog enable row level security;
create policy requirement_catalog_read on public.survey_requirement_catalog for select to authenticated using(active);
create policy requirement_catalog_admin on public.survey_requirement_catalog for all to authenticated using(public.is_master_admin()) with check(public.is_master_admin());

insert into public.survey_requirement_catalog(requirement_code,requirement_label,category,description,display_order) values
('SITE_IDENTITY','Site identification and general information','Site information','Site code, official name, owner, site type, scope, address, town, GPS and survey date.',10),
('TRAVEL_ACCESS','Travel and site access','Access','Travel starting reference point, distance, time, access road dimensions and access for truck/crane or lift.',20),
('SITE_ENVIRONMENT','Site environment and proposed foundation area','Environment','Trees, debris, wind, flooding, airport proximity, available foundation space and underground conditions.',30),
('TOWER_ROOFTOP','Existing tower or rooftop assessment','Structure','Record observed tower or rooftop information according to site type. No engineering certification by the Team Lead.',40),
('BTS_2G_3G','Existing 2G and 3G BTS equipment','BTS equipment','Capture applicable existing 2G/3G equipment details and photographs.',50),
('BTS_EXISTING','Existing BTS, BBU and cabinet information','BTS equipment','Indoor/outdoor BTS, existing BBU model, cabinet, rack U-space and existing equipment.',60),
('SYSTEM_MODULE_POSITION','Proposed System Module position and slab space','BTS positioning','Proposed System Module location, 1m x 1m slab space for pole mount and supporting photos/dimensions.',70),
('RF_MODULE_POSITION','Proposed RF Module position on tower','RF positioning','Proposed tower position, available pole/H-frame space, pole height, dual mount and additional pole requirements.',80),
('SHELTER_LAYOUT','Existing shelter layout','Drawings','Shelter layout showing equipment positions, racks, rectifier, batteries and other relevant equipment.',90),
('TRANSMISSION','Transmission information','Transmission','DDF, free E1 ports, Ethernet/optical ports, LAN/E1 cable type and lengths, serving IDU connectivity.',100),
('MW_DATA','Microwave (MW) data','MW','MW IDU make/model, location, capacity, protection, rack space and other fields confirmed by the technical lead.',110),
('AC_POWER','AC power and PDB','Power','Mains supply, voltage, generator, PDB free MCBs, breaker ratings and available spaces.',120),
('DC_POWER','DC power and rectifier','Power','Rectifier type, modules, DCDB, batteries, free MCBs, breaker ratings and power cable requirements.',130),
('ANTENNA_DATABASE','Antenna database by sector and frequency','Antenna system','Per-sector antenna count, frequency, manufacturer, model, type, ports, height, azimuth, tilt and mounting location.',140),
('FEEDER_JUMPER','Feeder, fibre, coax and jumper details','Cabling','Per-sector feeder type, size, length, quantities, jumper types, lengths and modification/grounding requirements.',150),
('CABLE_MANAGEMENT','Cable management system','Cabling','Roxtec, cable trays, covers, dimensions, rerouting and cable management condition.',160),
('EXTERNAL_ALARMS','External alarm terminations','Alarms','Alarm termination photographs at OVP and rectifier; cable reach and extension details.',170),
('GENERAL_SITE_PLAN','General site plan','Drawings','Dimensioned site plan showing tower, shelter, genset, BTS slab, cable trays, gantry poles and grounding/earth manholes.',180),
('PROPOSED_CABLE_LAYOUT','Proposed cable management layout','Drawings','Proposed cable management system layout and relevant sketches.',190),
('PANORAMA_GE','Panorama photographs and Google Earth snapshot','Photographic evidence','Panorama from H-frame height and Google Earth snapshot.',200),
('MATERIALS','Materialisation and material quantities','Materials','Feeder, jumper, cable clamp, grounding kit and cable tray/material requirements. Validate broken template formulas before use.',210),
('PHOTO_CHECKLIST_23','23-item TSSR photographic checklist','Photographic evidence','The 23 evidence categories in the source workbook checklist.',220)
on conflict(requirement_code) do nothing;

create or replace function public.seed_site_requirements()
returns trigger language plpgsql security definer set search_path=public as $$
begin
 insert into public.site_requirements(site_id,requirement_code,requirement_label,category,applicability,updated_by)
 select new.id,c.requirement_code,c.requirement_label,c.category,'pending',new.created_by
 from public.survey_requirement_catalog c where c.active
 on conflict(site_id,requirement_code) do nothing;
 return new;
end;
$$;
create trigger seed_site_requirements_after_insert after insert on public.sites
for each row execute function public.seed_site_requirements();

create or replace function public.purge_site(target_site_id uuid, confirmation_code text)
returns void language plpgsql security definer set search_path=public,storage as $$
declare site_code_value text;
begin
 if not public.is_master_admin() then raise exception 'Only Master Admins can permanently delete a TSSR.'; end if;
 select site_code into site_code_value from public.sites where id=target_site_id and deleted_at is not null for update;
 if site_code_value is null then raise exception 'Site must be archived before permanent deletion.'; end if;
 if upper(trim(confirmation_code)) <> upper(site_code_value) then raise exception 'Confirmation code does not match the site code.'; end if;
 insert into public.audit_events(site_id,actor_id,event_type,details)
 values(null,auth.uid(),'site_permanently_deleted',jsonb_build_object('site_id',target_site_id,'site_code',site_code_value,'note','Database record and Supabase evidence objects purged. External Google Drive workbook, if any, requires separate retention handling.'));
 delete from storage.objects where bucket_id='site-evidence' and name like target_site_id::text || '/%';
 delete from public.sites where id=target_site_id;
end;
$$;
revoke all on function public.purge_site(uuid,text) from public;
grant execute on function public.purge_site(uuid,text) to authenticated;
