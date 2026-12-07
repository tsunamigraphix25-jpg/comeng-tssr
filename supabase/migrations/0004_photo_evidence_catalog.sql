insert into public.survey_requirement_catalog(requirement_code,requirement_label,category,description,display_order) values
('PHOTO_SITE_INFORMATION','Photo: Site information','Photographic evidence','Site identification photo/evidence.',301),
('PHOTO_SITE_DIRECTION_SKETCH','Photo/drawing: Site direction sketch','Photographic evidence','Site direction sketch.',302),
('PHOTO_GENERAL_SITE_PLAN','Photo/drawing: General site plan','Photographic evidence','Dimensioned general site plan.',303),
('PHOTO_EXISTING_SHELTER_LAYOUT','Photo/drawing: Existing shelter layout','Photographic evidence','Existing shelter layout.',304),
('PHOTO_PROPOSED_BBU_RRU_POSITION','Photo: Proposed BBU and RRU position','Photographic evidence','Proposed BBU/System Module and RRU/RF Module positions.',305),
('PHOTO_PROPOSED_CABLE_LAYOUT','Photo/drawing: Proposed cable management layout','Photographic evidence','Proposed cable management system layout.',306),
('PHOTO_EXISTING_BBU_PORTS','Photo: Existing BBU and ports','Photographic evidence','Existing BBU equipment and visible ports.',307),
('PHOTO_PROPOSED_RRU_LOCATION','Photo: Proposed RRU location','Photographic evidence','Proposed RRU/RF Module mounting location.',308),
('PHOTO_EXISTING_HFRAME','Photo: Existing H-frame','Photographic evidence','Existing H-frame and available mounting space.',309),
('PHOTO_OUTDOOR_CABLE_MGT','Photo: Outdoor cable management','Photographic evidence','Existing outdoor cable management system.',310),
('PHOTO_TOWER_CABLE_MGT','Photo: Tower cable management','Photographic evidence','Cable management on the tower.',311),
('PHOTO_EXISTING_BBU_CABINET','Photo: Existing BBU cabinet','Photographic evidence','Existing BBU cabinet and available rack space.',312),
('PHOTO_FREE_MCB_PDB','Photo: Free MCB on PDB','Photographic evidence','PDB breaker arrangement and available MCBs.',313),
('PHOTO_RECTIFIER','Photo: Rectifier','Photographic evidence','Rectifier and module configuration.',314),
('PHOTO_MICROWAVE_RACK','Photo: Microwave rack','Photographic evidence','MW rack and installed IDU equipment.',315),
('PHOTO_COMMERCIAL_SUPPLY','Photo: Commercial supply','Photographic evidence','Commercial AC supply.',316),
('PHOTO_SHELTER','Photo: General shelter views','Photographic evidence','General photographs of the shelter.',317),
('PHOTO_TOWER','Photo: General tower views','Photographic evidence','General photographs of the tower.',318),
('PHOTO_SECTOR_PANORAMA','Photo: Panoramic view of each sector','Photographic evidence','Panoramic evidence for each applicable sector.',319),
('PHOTO_GENSET_ROOM','Photo: Genset room','Photographic evidence','Generator room and equipment.',320),
('PHOTO_SITE_COMPOUND','Photo: Site compound','Photographic evidence','General site compound.',321),
('PHOTO_SITE_ENTRANCE','Photo: Site entrance','Photographic evidence','Site entrance.',322),
('PHOTO_ACCESS_ROAD','Photo: Access road','Photographic evidence','Road and access route to the site.',323),
('PHOTO_GOOGLE_EARTH','Photo: Google Earth snapshot','Photographic evidence','Google Earth snapshot for site context.',324),
('PHOTO_EXISTING_2G_3G','Photo: Existing 2G and 3G BTS','Photographic evidence','Existing 2G/3G BTS equipment.',325),
('PHOTO_SYSTEM_MODULE_SLAB','Photo: System Module slab/pole-mount space','Photographic evidence','Available or proposed 1m x 1m slab space for System Module pole mount.',326),
('PHOTO_RF_MODULE_TOWER','Photo: Proposed RF Module position on tower','Photographic evidence','Available tower position for the RF Module.',327),
('PHOTO_ALARM_OVP','Photo: Alarm termination at OVP','Photographic evidence','External alarm termination at OVP.',328),
('PHOTO_ALARM_RECTIFIER','Photo: Alarm termination at rectifier','Photographic evidence','External alarm termination at rectifier.',329)
on conflict(requirement_code) do nothing;

insert into public.site_requirements(site_id,requirement_code,requirement_label,category,applicability,updated_by)
select s.id,c.requirement_code,c.requirement_label,c.category,'pending',coalesce(s.created_by,auth.uid())
from public.sites s cross join public.survey_requirement_catalog c
where c.active on conflict(site_id,requirement_code) do nothing;
