-- Read-only checks for the project owner after installation.
select tablename,rowsecurity from pg_tables where schemaname='public' order by tablename;
select table_name,count(*) as columns from information_schema.columns where table_schema='public' group by table_name order by table_name;
select schemaname,tablename,policyname,cmd from pg_policies where schemaname='public' order by tablename,policyname;
select 'parts' as catalog,count(*) from public.parts union all select 'service_types',count(*) from public.service_types union all select 'maintenance_rules',count(*) from public.maintenance_rules;
