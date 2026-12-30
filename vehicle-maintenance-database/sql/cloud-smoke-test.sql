-- Run as project owner after installation. Temporary test users and data are
-- created inside ONE transaction and rolled back. Never remove the rollback.
begin;

-- Create two customers (a and b) and one staff member. Their IDs are kept in
-- transaction-local settings, so every step below can read them.
select set_config('app.smoke.a',gen_random_uuid()::text,true),
       set_config('app.smoke.b',gen_random_uuid()::text,true),
       set_config('app.smoke.staff',gen_random_uuid()::text,true);
insert into auth.users(id,aud,role,email,raw_user_meta_data)
select x::uuid,'authenticated','authenticated','fyp-smoke-'||x||'@example.invalid',
       jsonb_build_object('full_name','Temporary FYP verification','role','admin')
from unnest(array[current_setting('app.smoke.a'),current_setting('app.smoke.b'),current_setting('app.smoke.staff')]) x;
update public.profiles set role='staff' where id=current_setting('app.smoke.staff')::uuid;
insert into public.vehicles(customer_id,vehicle_number,brand,model,manufacture_year,current_mileage)
values(current_setting('app.smoke.b')::uuid,'T'||left(replace(gen_random_uuid()::text,'-',''),20),'Demo','Verification',2020,10000);

-- Act as customer a: check data isolation, booking and blocked actions.
select set_config('request.jwt.claim.sub',current_setting('app.smoke.a'),true),
       set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('app.smoke.a'),'role','authenticated')::text,true);
set local role authenticated;
do $$
declare v uuid; a uuid; c uuid;
begin
  if (select count(*) from public.profiles where id in (current_setting('app.smoke.a')::uuid,current_setting('app.smoke.b')::uuid)) <> 1 then raise exception 'FAIL: profile isolation'; end if;
  if (select role from public.profiles where id=auth.uid()) <> 'customer' then raise exception 'FAIL: metadata role escalation'; end if;
  begin
    update public.profiles set role='admin' where id=auth.uid();
    raise exception 'FAIL: customer role change allowed';
  exception when insufficient_privilege then null; end;
  insert into public.vehicles(customer_id,vehicle_number,brand,model,manufacture_year,current_mileage)
    values(auth.uid(),'T'||left(replace(gen_random_uuid()::text,'-',''),20),'Demo','Verification',2020,10000) returning id into v;
  perform set_config('app.smoke.vehicle',v::text,true);
  if (select count(*) from public.vehicles where customer_id in (current_setting('app.smoke.a')::uuid,current_setting('app.smoke.b')::uuid)) <> 1 then raise exception 'FAIL: vehicle isolation'; end if;
  begin
    update public.vehicles set current_mileage=1 where id=v;
    raise exception 'FAIL: decreasing mileage allowed';
  exception when raise_exception then
    if sqlerrm not like 'Mileage cannot decrease%' then raise; end if;
  end;
  insert into public.appointments(vehicle_id,service_type_id,scheduled_date)
    values(v,'20000000-0000-4000-8000-000000000001',now()+interval '3 days') returning id into a;
  perform set_config('app.smoke.appointment',a::text,true);
  begin
    perform public.manage_appointment(a,'approved');
    raise exception 'FAIL: customer approved appointment';
  exception when raise_exception then
    if sqlerrm <> 'Workshop access required' then raise; end if;
  end;
  insert into public.ai_conversations default values returning id into c;
  perform set_config('app.smoke.conversation',c::text,true);
  insert into public.ai_messages(conversation_id,sender_role,content) values(c,'user','Temporary verification question');
  begin
    insert into public.ai_messages(conversation_id,sender_role,content,disclaimer) values(c,'assistant','Forged reply','Temporary test');
    raise exception 'FAIL: customer forged assistant reply';
  exception when insufficient_privilege then null; end;
end $$;

-- Act as customer b: customer a's data must not be visible.
select set_config('request.jwt.claim.sub',current_setting('app.smoke.b'),true),
       set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('app.smoke.b'),'role','authenticated')::text,true);
do $$ begin
  if exists(select 1 from public.vehicles where id=current_setting('app.smoke.vehicle')::uuid) then raise exception 'FAIL: other customer saw vehicle'; end if;
  if exists(select 1 from public.ai_messages where conversation_id=current_setting('app.smoke.conversation')::uuid) then raise exception 'FAIL: other customer saw AI messages'; end if;
end $$;

-- Act as staff: approve and complete the booking, but not read private AI messages.
select set_config('request.jwt.claim.sub',current_setting('app.smoke.staff'),true),
       set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('app.smoke.staff'),'role','authenticated')::text,true);
do $$
declare job uuid; v uuid=current_setting('app.smoke.vehicle')::uuid; a uuid=current_setting('app.smoke.appointment')::uuid;
begin
  if not exists(select 1 from public.vehicles where id=v) then raise exception 'FAIL: workshop vehicle access'; end if;
  if exists(select 1 from public.ai_messages where conversation_id=current_setting('app.smoke.conversation')::uuid) then raise exception 'FAIL: staff saw private AI messages'; end if;
  perform public.manage_appointment(a,'approved');
  job=public.complete_service(v,10100,120,a,null,current_date,'Temporary verification',jsonb_build_array(jsonb_build_object('part_id','10000000-0000-4000-8000-000000000001','quantity',1,'cost',50)));
  if (select status from public.appointments where id=a) <> 'completed' then raise exception 'FAIL: service completion'; end if;
  if (select current_mileage from public.vehicles where id=v) <> 10100 then raise exception 'FAIL: service mileage'; end if;
  if not exists(select 1 from public.service_record_parts where service_record_id=job) then raise exception 'FAIL: replaced parts'; end if;
end $$;

-- Act as a visitor who is not signed in: all access must be refused.
reset role;
select set_config('request.jwt.claim.sub','',true),set_config('request.jwt.claims','{"role":"anon"}',true);
set local role anon;
do $$ begin
  begin
    perform 1 from public.vehicles limit 1;
    raise exception 'FAIL: anonymous data access';
  exception when insufficient_privilege then null; end;
end $$;

-- Remove all the test data.
reset role;
rollback;
