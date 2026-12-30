-- Run as project owner in the Supabase SQL Editor AFTER signing up in Auth.
-- Replace this exact email. Fails safely if the user does not exist.
do $$
declare target uuid;
begin
  select id into strict target from auth.users where lower(email)=lower('REPLACE_WITH_YOUR_EMAIL');
  update public.profiles set role='admin' where id=target;
  raise notice 'Administrator assigned to user %',target;
end $$;
-- Teammates who need the Supabase Table Editor must ALSO receive organization
-- invitations in the Dashboard. App roles and platform memberships are separate.
