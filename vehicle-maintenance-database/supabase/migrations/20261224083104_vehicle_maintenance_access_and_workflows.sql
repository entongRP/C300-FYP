begin;
-- Explicit privileges plus RLS. No anonymous application access.
revoke all on all tables in schema public from public,anon,authenticated;
grant usage on schema public,private to authenticated;
grant all on all tables in schema public to service_role;

do $$ declare t text; begin
  for t in select tablename from pg_tables where schemaname='public' loop
    execute format('alter table public.%I enable row level security',t);
  end loop;
end $$;

grant select on public.profiles to authenticated;
grant update(full_name,phone) on public.profiles to authenticated;
create policy profiles_read on public.profiles for select to authenticated using(id=(select auth.uid()) or (select private.is_workshop()));
create policy profiles_update on public.profiles for update to authenticated using(id=(select auth.uid())) with check(id=(select auth.uid()));

grant select,insert on public.vehicles to authenticated;
grant update(brand,model,manufacture_year,current_mileage,is_primary,archived_at) on public.vehicles to authenticated;
create policy vehicles_read on public.vehicles for select to authenticated using(customer_id=(select auth.uid()) or (select private.is_workshop()));
create policy vehicles_insert on public.vehicles for insert to authenticated with check(customer_id=(select auth.uid()) or (select private.is_workshop()));
create policy vehicles_update on public.vehicles for update to authenticated using(customer_id=(select auth.uid()) or (select private.is_workshop())) with check(customer_id=(select auth.uid()) or (select private.is_workshop()));

grant select on public.vehicle_mileage_logs to authenticated;
create policy mileage_read on public.vehicle_mileage_logs for select to authenticated using(private.owns_vehicle(vehicle_id) or (select private.is_workshop()));

grant select,insert,update on public.parts,public.maintenance_rules,public.service_types,public.promotions,public.knowledge_articles to authenticated;
create policy parts_read on public.parts for select to authenticated using(is_active or (select private.is_workshop()));
create policy parts_insert on public.parts for insert to authenticated with check((select private.is_admin()));
create policy parts_update on public.parts for update to authenticated using((select private.is_admin())) with check((select private.is_admin()));
create policy rules_read on public.maintenance_rules for select to authenticated using(is_active or (select private.is_workshop()));
create policy rules_insert on public.maintenance_rules for insert to authenticated with check((select private.is_admin()));
create policy rules_update on public.maintenance_rules for update to authenticated using((select private.is_admin())) with check((select private.is_admin()));
create policy service_types_read on public.service_types for select to authenticated using(is_active or (select private.is_workshop()));
create policy service_types_insert on public.service_types for insert to authenticated with check((select private.is_admin()));
create policy service_types_update on public.service_types for update to authenticated using((select private.is_admin())) with check((select private.is_admin()));
create policy promotions_read on public.promotions for select to authenticated using((is_active and current_date between start_date and end_date) or (select private.is_workshop()));
create policy promotions_insert on public.promotions for insert to authenticated with check((select private.is_admin()));
create policy promotions_update on public.promotions for update to authenticated using((select private.is_admin())) with check((select private.is_admin()));
create policy articles_read on public.knowledge_articles for select to authenticated using(approval_status='approved' or (select private.is_admin()));
create policy articles_insert on public.knowledge_articles for insert to authenticated with check((select private.is_admin()) and created_by=(select auth.uid()));
create policy articles_update on public.knowledge_articles for update to authenticated using((select private.is_admin())) with check((select private.is_admin()));

grant select,insert,update on public.vehicle_parts to authenticated;
create policy vehicle_parts_read on public.vehicle_parts for select to authenticated using(private.owns_vehicle(vehicle_id) or (select private.is_workshop()));
create policy vehicle_parts_insert on public.vehicle_parts for insert to authenticated with check((select private.is_workshop()));
create policy vehicle_parts_update on public.vehicle_parts for update to authenticated using((select private.is_workshop())) with check((select private.is_workshop()));

grant select,insert on public.appointments to authenticated;
create policy appointments_read on public.appointments for select to authenticated using(private.owns_vehicle(vehicle_id) or (select private.is_workshop()));
create policy appointments_insert on public.appointments for insert to authenticated with check(requested_by=(select auth.uid()) and status='pending' and (private.owns_vehicle(vehicle_id) or (select private.is_workshop())));
-- Updates go through functions that validate cancellation and rescheduling.
grant select on public.appointment_status_history to authenticated;
create policy appointment_history_read on public.appointment_status_history for select to authenticated using(exists(select 1 from public.appointments a where a.id=appointment_id));

grant select on public.service_records,public.service_record_parts to authenticated;
create policy records_read on public.service_records for select to authenticated using(private.owns_vehicle(vehicle_id) or (select private.is_workshop()));
create policy record_parts_read on public.service_record_parts for select to authenticated using(exists(select 1 from public.service_records s where s.id=service_record_id));

grant select,insert,update on public.maintenance_reminders to authenticated;
create policy reminders_read on public.maintenance_reminders for select to authenticated using(private.owns_vehicle(vehicle_id) or (select private.is_workshop()));
create policy reminders_insert on public.maintenance_reminders for insert to authenticated with check((select private.is_workshop()));
create policy reminders_update on public.maintenance_reminders for update to authenticated using((select private.is_workshop())) with check((select private.is_workshop()));

grant select,insert,update on public.retention_followups to authenticated;
create policy followups_read on public.retention_followups for select to authenticated using((select private.is_workshop()));
create policy followups_insert on public.retention_followups for insert to authenticated with check((select private.is_workshop()));
create policy followups_update on public.retention_followups for update to authenticated using((select private.is_workshop())) with check((select private.is_workshop()));

grant select,insert on public.notifications to authenticated;
grant update(is_read) on public.notifications to authenticated;
create policy notifications_read on public.notifications for select to authenticated using(customer_id=(select auth.uid()) or (select private.is_workshop()));
create policy notifications_insert on public.notifications for insert to authenticated with check((select private.is_workshop()));
create policy notifications_update on public.notifications for update to authenticated using(customer_id=(select auth.uid())) with check(customer_id=(select auth.uid()));

grant select,insert on public.loyalty_transactions to authenticated;
create policy loyalty_read on public.loyalty_transactions for select to authenticated using(customer_id=(select auth.uid()) or (select private.is_workshop()));
create policy loyalty_insert on public.loyalty_transactions for insert to authenticated with check((select private.is_admin()));

grant select,insert on public.ai_conversations,public.ai_messages to authenticated;
create policy conversations_read on public.ai_conversations for select to authenticated using(customer_id=(select auth.uid()));
create policy conversations_insert on public.ai_conversations for insert to authenticated with check(customer_id=(select auth.uid()));
create policy messages_read on public.ai_messages for select to authenticated using(exists(select 1 from public.ai_conversations c where c.id=conversation_id and c.customer_id=(select auth.uid())));
create policy messages_insert on public.ai_messages for insert to authenticated with check(sender_role='user' and exists(select 1 from public.ai_conversations c where c.id=conversation_id and c.customer_id=(select auth.uid())));

create function private.cancel_appointment(p_appointment_id uuid,p_reason text default null)
returns void language plpgsql security definer set search_path = '' as $$
declare a public.appointments;
begin
  select * into a from public.appointments where id=p_appointment_id for update;
  if not found or not(private.owns_vehicle(a.vehicle_id) or private.is_workshop()) then raise exception 'Appointment unavailable'; end if;
  if not private.is_workshop() and (a.status not in ('pending','approved','rescheduled') or a.scheduled_date <= now()) then raise exception 'Contact the workshop to cancel this appointment'; end if;
  update public.appointments set status='cancelled',status_reason=left(p_reason,2000) where id=a.id;
end; $$;

create function private.manage_appointment(p_appointment_id uuid,p_status text,p_scheduled_date timestamptz default null,p_reason text default null)
returns void language plpgsql security definer set search_path = '' as $$
declare a public.appointments;
begin
  if not private.is_workshop() then raise exception 'Workshop access required'; end if;
  select * into a from public.appointments where id=p_appointment_id for update;
  if not found then raise exception 'Appointment unavailable'; end if;
  if p_status='completed' then raise exception 'Use complete_service to complete servicing'; end if;
  if p_scheduled_date is not null and p_scheduled_date is distinct from a.scheduled_date and p_status <> 'rescheduled' then raise exception 'Use rescheduled status when changing the booking time'; end if;
  update public.appointments set status=p_status,scheduled_date=coalesce(p_scheduled_date,scheduled_date),status_reason=left(p_reason,2000) where id=a.id;
  insert into public.notifications(customer_id,appointment_id,type,message)
  select customer_id,a.id,'appointment','Your appointment is now '||p_status||'. Scheduled: '||to_char(coalesce(p_scheduled_date,a.scheduled_date) at time zone 'Asia/Singapore','DD Mon YYYY HH24:MI')||' SGT.' from public.vehicles where id=a.vehicle_id;
end; $$;

-- One transaction records a completed job, replaced parts and the new mileage.
-- p_parts: [{"part_id":"UUID","quantity":1,"cost":25.00}]; cost is line total.
create function private.complete_service(
  p_vehicle_id uuid,p_mileage integer,p_total_cost numeric,
  p_appointment_id uuid default null,p_service_type_id uuid default null,
  p_service_date date default current_date,p_remarks text default '',p_parts jsonb default '[]'::jsonb
) returns uuid language plpgsql security definer set search_path = '' as $$
declare v public.vehicles; a public.appointments; job uuid; line jsonb; line_sum numeric; partid uuid;
begin
  if not private.is_workshop() then raise exception 'Workshop access required'; end if;
  -- Lock booking first, matching manage/cancel, then vehicle to prevent races.
  if p_appointment_id is not null then
    select * into a from public.appointments where id=p_appointment_id for update;
    if not found or a.vehicle_id <> p_vehicle_id or a.status not in ('approved','rescheduled','in_progress') then raise exception 'Appointment must be approved and belong to this vehicle'; end if;
    if p_service_type_id is not null and p_service_type_id <> a.service_type_id then raise exception 'Service type must match appointment'; end if;
  end if;
  select * into v from public.vehicles where id=p_vehicle_id and archived_at is null for update;
  if not found then raise exception 'Vehicle unavailable'; end if;
  if p_mileage is null or p_mileage < v.current_mileage then raise exception 'Service mileage must be at least the current mileage'; end if;
  if p_service_date is null or p_service_date > current_date then raise exception 'Service date cannot be in the future'; end if;
  if exists(select 1 from public.service_records where vehicle_id=p_vehicle_id and service_date > p_service_date) then raise exception 'Import older service history separately; completed jobs must follow the latest service date'; end if;
  if p_parts is null or jsonb_typeof(p_parts) <> 'array' then raise exception 'Parts must be a JSON array'; end if;
  if exists(select 1 from jsonb_array_elements(p_parts) x where not(x ? 'part_id' and x ? 'quantity' and x ? 'cost') or (x->>'quantity') is null or (x->>'cost') is null) then raise exception 'Each part needs part_id, quantity and line cost'; end if;
  select coalesce(sum((x->>'cost')::numeric),0) into line_sum from jsonb_array_elements(p_parts) x;
  if p_total_cost is null or p_total_cost < line_sum or p_total_cost < 0 then raise exception 'Total must cover all part line costs'; end if;
  insert into public.service_records(vehicle_id,appointment_id,serviced_by,service_type_id,service_date,mileage,total_cost,remarks)
  values(p_vehicle_id,p_appointment_id,auth.uid(),coalesce(p_service_type_id,a.service_type_id),p_service_date,p_mileage,p_total_cost,coalesce(p_remarks,'')) returning id into job;
  for line in select value from jsonb_array_elements(p_parts) loop
    partid=(line->>'part_id')::uuid;
    if not exists(select 1 from public.parts where id=partid and is_active) then raise exception 'Part is unavailable'; end if;
    insert into public.service_record_parts(service_record_id,part_id,quantity,cost) values(job,partid,(line->>'quantity')::numeric,(line->>'cost')::numeric);
    insert into public.vehicle_parts(vehicle_id,part_id,last_replaced_date,last_replacement_mileage,condition_status,inspected_at)
      values(p_vehicle_id,partid,p_service_date,p_mileage,'good',now())
      on conflict(vehicle_id,part_id) do update set last_replaced_date=excluded.last_replaced_date,last_replacement_mileage=excluded.last_replacement_mileage,next_replacement_mileage=null,condition_status='good',condition_notes='',inspected_at=excluded.inspected_at;
    update public.maintenance_reminders r set status='completed'
      from public.maintenance_rules mr where r.rule_id=mr.id and mr.part_id=partid and r.vehicle_id=p_vehicle_id and r.status in ('pending','sent','acknowledged');
  end loop;
  perform set_config('app.mileage_source','service',true);
  update public.vehicles set current_mileage=p_mileage where id=p_vehicle_id;
  perform set_config('app.mileage_source','',true);
  if p_appointment_id is not null then update public.appointments set status='completed' where id=p_appointment_id; end if;
  insert into public.notifications(customer_id,appointment_id,type,message)
    values(v.customer_id,p_appointment_id,'general','Your service record is available in your digital service booklet.');
  return job;
end; $$;

create function private.generate_maintenance_reminders() returns integer language plpgsql security definer set search_path = '' as $$
declare n integer;
begin
  if not private.is_workshop() and coalesce((select auth.jwt()->>'role'),'') <> 'service_role' then raise exception 'Workshop or trusted scheduler access required'; end if;
  insert into public.maintenance_reminders(vehicle_id,rule_id,due_date,due_mileage)
    select vp.vehicle_id,r.id,
      case when r.interval_type='time_months' then (vp.last_replaced_date + make_interval(months=>r.interval_value))::date end,
      case when r.interval_type='mileage_km' then vp.last_replacement_mileage+r.interval_value end
    from public.vehicle_parts vp join public.vehicles v on v.id=vp.vehicle_id
    join public.maintenance_rules r on r.part_id=vp.part_id and r.is_active
    where v.archived_at is null and (
      (r.interval_type='mileage_km' and vp.last_replacement_mileage is not null and v.current_mileage >= vp.last_replacement_mileage+r.interval_value-r.reminder_threshold) or
      (r.interval_type='time_months' and vp.last_replaced_date is not null and current_date >= (vp.last_replaced_date+make_interval(months=>r.interval_value))::date-r.reminder_threshold)
    ) on conflict do nothing;
  get diagnostics n = row_count;
  insert into public.notifications(customer_id,reminder_id,type,message)
    select v.customer_id,r.id,'maintenance',p.part_name||' maintenance is due'||case when r.due_mileage is not null then ' at '||r.due_mileage||' km.' else ' on '||r.due_date||'.' end||' Please book an inspection.'
    from public.maintenance_reminders r join public.vehicles v on v.id=r.vehicle_id
    join public.maintenance_rules mr on mr.id=r.rule_id join public.parts p on p.id=mr.part_id
    where r.status='pending' on conflict do nothing;
  update public.maintenance_reminders r set status='sent',sent_timestamp=now()
    where r.status='pending' and exists(select 1 from public.notifications n where n.reminder_id=r.id);
  return n;
end; $$;

create view public.vehicle_service_summary with (security_invoker=true) as
select v.id as vehicle_id,v.customer_id,v.vehicle_number,v.current_mileage,
  (select max(s.service_date) from public.service_records s where s.vehicle_id=v.id) as last_service_date,
  (select min(a.scheduled_date) from public.appointments a where a.vehicle_id=v.id and a.status in ('pending','approved','rescheduled') and a.scheduled_date > now()) as next_appointment_at,
  (select min(r.due_date) from public.maintenance_reminders r where r.vehicle_id=v.id and r.status in ('pending','sent','acknowledged')) as next_reminder_date,
  (select count(*) from public.vehicle_parts p where p.vehicle_id=v.id and p.condition_status='replace_soon') as parts_replace_soon,
  (select count(*) from public.vehicle_parts p where p.vehicle_id=v.id and p.condition_status='unknown') as parts_unknown
from public.vehicles v where v.archived_at is null;
create view public.loyalty_balances with (security_invoker=true) as
select customer_id,sum(points)::bigint as points_balance from public.loyalty_transactions group by customer_id;
revoke all on public.vehicle_service_summary,public.loyalty_balances from public,anon,authenticated;
grant select on public.vehicle_service_summary,public.loyalty_balances to authenticated,service_role;

create function private.workshop_metrics() returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  if not private.is_workshop() then raise exception 'Workshop access required'; end if;
  return jsonb_build_object(
    'pending_bookings',(select count(*) from public.appointments where status='pending'),
    'bookings_this_month',(select count(*) from public.appointments where scheduled_date >= date_trunc('month',now() at time zone 'Asia/Singapore') at time zone 'Asia/Singapore' and scheduled_date < (date_trunc('month',now() at time zone 'Asia/Singapore')+interval '1 month') at time zone 'Asia/Singapore'),
    'open_followups',(select count(*) from public.retention_followups where status in ('open','contacted')),
    'vehicles_with_due_reminders',(select count(distinct vehicle_id) from public.maintenance_reminders where status in ('pending','sent','acknowledged') and (due_date <= current_date or due_mileage <= (select current_mileage from public.vehicles where id=vehicle_id))),
    'common_service_categories',(select coalesce(jsonb_agg(x),'[]'::jsonb) from (select t.name,count(*) as services from public.service_records s join public.service_types t on t.id=s.service_type_id group by t.name order by services desc limit 5) x)
  );
end; $$;

-- Exposed API wrappers are SECURITY INVOKER. Privileged implementations remain
-- outside the API schemas and validate the caller independently.
create function public.cancel_appointment(p_appointment_id uuid,p_reason text default null)
returns void language sql security invoker set search_path = '' as $$
  select private.cancel_appointment(p_appointment_id,p_reason);
$$;
create function public.manage_appointment(p_appointment_id uuid,p_status text,p_scheduled_date timestamptz default null,p_reason text default null)
returns void language sql security invoker set search_path = '' as $$
  select private.manage_appointment(p_appointment_id,p_status,p_scheduled_date,p_reason);
$$;
create function public.complete_service(
  p_vehicle_id uuid,p_mileage integer,p_total_cost numeric,
  p_appointment_id uuid default null,p_service_type_id uuid default null,
  p_service_date date default current_date,p_remarks text default '',p_parts jsonb default '[]'::jsonb
) returns uuid language sql security invoker set search_path = '' as $$
  select private.complete_service(p_vehicle_id,p_mileage,p_total_cost,p_appointment_id,p_service_type_id,p_service_date,p_remarks,p_parts);
$$;
create function public.generate_maintenance_reminders() returns integer language sql security invoker set search_path = '' as $$
  select private.generate_maintenance_reminders();
$$;
create function public.workshop_metrics() returns jsonb language sql security invoker set search_path = '' as $$
  select private.workshop_metrics();
$$;

-- Functions otherwise grant EXECUTE to PUBLIC by default.
revoke all on all functions in schema private from public,anon,authenticated,service_role;
grant execute on function private.app_role(),private.is_workshop(),private.is_admin(),private.owns_vehicle(uuid) to authenticated;
grant execute on function private.cancel_appointment(uuid,text),private.manage_appointment(uuid,text,timestamptz,text),private.complete_service(uuid,integer,numeric,uuid,uuid,date,text,jsonb),private.generate_maintenance_reminders(),private.workshop_metrics() to authenticated;
grant usage on schema private to service_role;
grant execute on function private.generate_maintenance_reminders() to service_role;
revoke all on function public.cancel_appointment(uuid,text),public.manage_appointment(uuid,text,timestamptz,text),public.complete_service(uuid,integer,numeric,uuid,uuid,date,text,jsonb),public.generate_maintenance_reminders(),public.workshop_metrics() from public,anon;
grant execute on function public.cancel_appointment(uuid,text),public.manage_appointment(uuid,text,timestamptz,text),public.complete_service(uuid,integer,numeric,uuid,uuid,date,text,jsonb),public.generate_maintenance_reminders(),public.workshop_metrics() to authenticated;
grant execute on function public.generate_maintenance_reminders() to service_role;
commit;
