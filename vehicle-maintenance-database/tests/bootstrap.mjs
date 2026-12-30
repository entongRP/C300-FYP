// Test-only Auth adapter. Production uses Supabase-managed auth.users/auth.uid().
export async function bootstrap(db) {
  await db.exec(`
    create role anon nologin;
    create role authenticated nologin;
    create role service_role nologin bypassrls;
    alter default privileges in schema public grant all on tables to anon,authenticated,service_role;
    alter default privileges in schema public grant all on sequences to anon,authenticated,service_role;
    alter default privileges in schema public grant execute on functions to anon,authenticated,service_role;
    create schema auth;
    create table auth.users(id uuid primary key,email text unique,raw_user_meta_data jsonb not null default '{}');
    create function auth.uid() returns uuid language sql stable as $$
      select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid;
    $$;
    create function auth.role() returns text language sql stable as $$
      select nullif(current_setting('request.jwt.claim.role',true),'');
    $$;
    create function auth.jwt() returns jsonb language sql stable as $$
      select jsonb_build_object('sub',nullif(current_setting('request.jwt.claim.sub',true),''),'role',nullif(current_setting('request.jwt.claim.role',true),''));
    $$;
    grant usage on schema auth to authenticated,anon,service_role;
    grant execute on all functions in schema auth to authenticated,anon,service_role;
  `);
}
