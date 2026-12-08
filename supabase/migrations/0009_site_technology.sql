ALTER TABLE public.sites
ADD COLUMN technology text;

ALTER TABLE public.sites
ADD CONSTRAINT sites_technology_check
CHECK (technology IS NULL OR technology IN ('Ericsson', 'Nokia'));

COMMENT ON COLUMN public.sites.technology IS
'Site technology: Ericsson or Nokia. NULL means a Master Admin has not classified the site yet.';
