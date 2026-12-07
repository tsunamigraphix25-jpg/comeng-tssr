-- Add the pending value in its own migration so PostgreSQL can commit the enum change before it is used.
alter type public.applicability add value if not exists 'pending' before 'required';
