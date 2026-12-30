-- Read-only checks for the project owner after installation.

-- Every table should show rowsecurity = true.
select tablename, rowsecurity
from pg_tables
where schemaname = 'public'
order by tablename;

-- Number of columns in each table and view. Compare with docs/DATA_DICTIONARY.md.
select table_name, count(*) as columns
from information_schema.columns
where table_schema = 'public'
group by table_name
order by table_name;

-- Access policies on each table.
select schemaname, tablename, policyname, cmd
from pg_policies
where schemaname = 'public'
order by tablename, policyname;

-- Rows in the catalog tables filled by the seed data.
select 'parts' as catalog, count(*) from public.parts
union all
select 'service_types', count(*) from public.service_types
union all
select 'maintenance_rules', count(*) from public.maintenance_rules;
