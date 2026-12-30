begin;
-- These are rule-based estimates from manually entered data, not diagnostics.
create view public.vehicle_part_condition with (security_invoker=true) as
select vp.id as vehicle_part_id,vp.vehicle_id,vp.part_id,p.part_name,
  vp.condition_status as inspected_condition,
  case
    when vp.condition_status='replace_soon' or coalesce(r.overdue,false) then 'replace_soon'
    when vp.condition_status='monitor' or coalesce(r.approaching,false) then 'monitor'
    when vp.condition_status='good' or coalesce(r.has_baseline,false) then 'good'
    else 'unknown'
  end as estimated_condition,
  vp.condition_notes,vp.last_replaced_date,vp.last_replacement_mileage,vp.inspected_at,
  'Rule-based estimate only. A professional inspection is required to assess actual condition.'::text as explanation
from public.vehicle_parts vp
join public.vehicles v on v.id=vp.vehicle_id
join public.parts p on p.id=vp.part_id
left join lateral (
  select
    bool_or((mr.interval_type='mileage_km' and vp.last_replacement_mileage is not null) or (mr.interval_type='time_months' and vp.last_replaced_date is not null)) as has_baseline,
    bool_or(case when mr.interval_type='mileage_km' then v.current_mileage >= vp.last_replacement_mileage+mr.interval_value
      else current_date >= (vp.last_replaced_date+make_interval(months=>mr.interval_value))::date end) as overdue,
    bool_or(case when mr.interval_type='mileage_km' then v.current_mileage >= vp.last_replacement_mileage+mr.interval_value-mr.reminder_threshold
      else current_date >= (vp.last_replaced_date+make_interval(months=>mr.interval_value))::date-mr.reminder_threshold end) as approaching
  from public.maintenance_rules mr where mr.part_id=vp.part_id and mr.is_active
) r on true;

create view public.vehicle_health_estimate with (security_invoker=true) as
select vehicle_id,
  round(avg(case estimated_condition when 'good' then 100 when 'monitor' then 60 when 'replace_soon' then 20 end))::integer as estimated_health_score,
  count(*) filter(where estimated_condition <> 'unknown') as parts_with_known_condition,
  count(*) filter(where estimated_condition='unknown') as parts_without_condition,
  'Illustrative score from tracked parts only; no sensor data or diagnosis.'::text as explanation
from public.vehicle_part_condition group by vehicle_id;
revoke all on public.vehicle_part_condition,public.vehicle_health_estimate from public,anon,authenticated;
grant select on public.vehicle_part_condition,public.vehicle_health_estimate to authenticated,service_role;

create function private.set_primary_vehicle(p_vehicle_id uuid) returns void language plpgsql security definer set search_path = '' as $$
declare owner_id uuid;
begin
  select customer_id into owner_id from public.vehicles where id=p_vehicle_id and archived_at is null;
  if not found or not(owner_id=auth.uid() or private.is_workshop()) then raise exception 'Vehicle unavailable'; end if;
  -- Lock customer first to serialize concurrent primary-vehicle changes.
  perform 1 from public.profiles where id=owner_id for update;
  update public.vehicles set is_primary=false where customer_id=owner_id and is_primary;
  update public.vehicles set is_primary=true where id=p_vehicle_id;
end; $$;

create function private.at_risk_customers(p_overdue_days integer default 30)
returns table(customer_id uuid,vehicle_id uuid,vehicle_number text,overdue_reminders bigint)
language plpgsql security definer set search_path = '' as $$
begin
  if not private.is_workshop() then raise exception 'Workshop access required'; end if;
  if p_overdue_days is null or p_overdue_days < 0 then raise exception 'Overdue days must be nonnegative'; end if;
  return query select v.customer_id,v.id,v.vehicle_number,count(*)
    from public.vehicles v join public.maintenance_reminders r on r.vehicle_id=v.id
    where v.archived_at is null and r.status in ('pending','sent','acknowledged')
      and (r.due_date <= current_date-p_overdue_days or r.due_mileage < v.current_mileage)
    group by v.customer_id,v.id,v.vehicle_number;
end; $$;
create function public.set_primary_vehicle(p_vehicle_id uuid) returns void language sql security invoker set search_path = '' as $$
  select private.set_primary_vehicle(p_vehicle_id);
$$;
create function public.at_risk_customers(p_overdue_days integer default 30)
returns table(customer_id uuid,vehicle_id uuid,vehicle_number text,overdue_reminders bigint)
language sql security invoker set search_path = '' as $$
  select * from private.at_risk_customers(p_overdue_days);
$$;
revoke all on function private.set_primary_vehicle(uuid),private.at_risk_customers(integer) from public,anon,authenticated,service_role;
grant execute on function private.set_primary_vehicle(uuid),private.at_risk_customers(integer) to authenticated;
revoke all on function public.set_primary_vehicle(uuid),public.at_risk_customers(integer) from public,anon;
grant execute on function public.set_primary_vehicle(uuid),public.at_risk_customers(integer) to authenticated;
commit;
