-- GENERATED: run npm run build:install after adding migrations.
-- NEW SUPABASE PROJECTS ONLY. Apply this whole file in one SQL Editor run.
-- For an existing application database, review and apply individual migrations.

begin;

-- SOURCE: 20261224083058_vehicle_maintenance_initial_schema.sql
-- Initial schema. Apply once to a new Supabase project; use new migrations for changes.
create schema if not exists private;
revoke all on schema private from public;

create table public.profiles (
  id uuid primary key references auth.users(id) on delete restrict,
  full_name text not null default '' check (length(full_name) <= 160),
  phone text check (length(phone) <= 32),
  role text not null default 'customer' check (role in ('customer','staff','mechanic','admin')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.vehicles (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles(id) on delete restrict,
  vehicle_number text not null unique check (vehicle_number = upper(trim(vehicle_number)) and length(vehicle_number) between 1 and 24),
  brand text not null check (length(trim(brand)) between 1 and 80),
  model text not null check (length(trim(model)) between 1 and 100),
  manufacture_year smallint not null check (manufacture_year between 1900 and 2100),
  current_mileage integer not null default 0 check (current_mileage >= 0),
  is_primary boolean not null default false,
  archived_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index vehicles_one_primary on public.vehicles(customer_id) where is_primary and archived_at is null;
create index vehicles_customer on public.vehicles(customer_id);

create table public.vehicle_mileage_logs (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid not null references public.vehicles(id) on delete restrict,
  mileage integer not null check (mileage >= 0),
  recorded_by uuid references public.profiles(id) on delete restrict,
  source text not null check (source in ('manual','service')),
  recorded_at timestamptz not null default now()
);
create index mileage_vehicle_date on public.vehicle_mileage_logs(vehicle_id,recorded_at desc);

create table public.parts (
  id uuid primary key default gen_random_uuid(),
  part_name text not null unique check (length(trim(part_name)) between 1 and 120),
  description text not null default '',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.vehicle_parts (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid not null references public.vehicles(id) on delete restrict,
  part_id uuid not null references public.parts(id) on delete restrict,
  last_replaced_date date,
  last_replacement_mileage integer check (last_replacement_mileage >= 0),
  next_replacement_mileage integer check (next_replacement_mileage >= 0),
  condition_status text not null default 'unknown' check (condition_status in ('unknown','good','monitor','replace_soon')),
  condition_notes text not null default '',
  inspected_at timestamptz,
  updated_at timestamptz not null default now(),
  unique(vehicle_id,part_id),
  check (next_replacement_mileage is null or last_replacement_mileage is null or next_replacement_mileage >= last_replacement_mileage)
);
create index vehicle_parts_part on public.vehicle_parts(part_id);

create table public.maintenance_rules (
  id uuid primary key default gen_random_uuid(),
  part_id uuid not null references public.parts(id) on delete restrict,
  interval_type text not null check (interval_type in ('mileage_km','time_months')),
  interval_value integer not null check (interval_value > 0),
  reminder_threshold integer not null default 0 check (reminder_threshold >= 0),
  is_active boolean not null default true,
  guidance text not null default '',
  updated_at timestamptz not null default now(),
  unique(part_id,interval_type),
  check (interval_type <> 'mileage_km' or reminder_threshold <= interval_value)
);

create table public.service_types (
  id uuid primary key default gen_random_uuid(),
  name text not null unique check (length(trim(name)) between 1 and 120),
  description text not null default '',
  duration_minutes integer not null default 60 check (duration_minutes > 0),
  is_active boolean not null default true,
  updated_at timestamptz not null default now()
);

create table public.appointments (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid not null references public.vehicles(id) on delete restrict,
  service_type_id uuid not null references public.service_types(id) on delete restrict,
  requested_by uuid not null default auth.uid() references public.profiles(id) on delete restrict,
  scheduled_date timestamptz not null,
  notes text not null default '' check (length(notes) <= 4000),
  status text not null default 'pending' check (status in ('pending','approved','rescheduled','in_progress','completed','rejected','cancelled')),
  status_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(id,vehicle_id)
);
create index appointments_vehicle_date on public.appointments(vehicle_id,scheduled_date desc);
create index appointments_status_date on public.appointments(status,scheduled_date);
create index appointments_requester on public.appointments(requested_by);
create index appointments_service_type on public.appointments(service_type_id);
create unique index appointments_no_duplicate_vehicle_slot on public.appointments(vehicle_id,scheduled_date)
  where status not in ('cancelled','rejected');

create table public.appointment_status_history (
  id uuid primary key default gen_random_uuid(),
  appointment_id uuid not null references public.appointments(id) on delete restrict,
  old_status text,
  new_status text not null,
  reason text,
  changed_by uuid references public.profiles(id) on delete restrict,
  changed_at timestamptz not null default now()
);
create index appointment_history_parent on public.appointment_status_history(appointment_id,changed_at);

create table public.service_records (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid not null references public.vehicles(id) on delete restrict,
  appointment_id uuid unique,
  serviced_by uuid not null references public.profiles(id) on delete restrict,
  service_type_id uuid references public.service_types(id) on delete restrict,
  service_date date not null default current_date,
  mileage integer not null check (mileage >= 0),
  total_cost numeric(12,2) not null default 0 check (total_cost between 0 and 9999999999.99),
  currency char(3) not null default 'SGD' check (currency ~ '^[A-Z]{3}$'),
  remarks text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key(appointment_id,vehicle_id) references public.appointments(id,vehicle_id) on delete restrict
);
create index service_records_vehicle_date on public.service_records(vehicle_id,service_date desc);
create index service_records_technician on public.service_records(serviced_by);
create index service_records_type on public.service_records(service_type_id);

create table public.service_record_parts (
  id uuid primary key default gen_random_uuid(),
  service_record_id uuid not null references public.service_records(id) on delete restrict,
  part_id uuid not null references public.parts(id) on delete restrict,
  quantity numeric(10,2) not null check (quantity > 0 and quantity <= 99999999.99),
  cost numeric(12,2) not null check (cost between 0 and 9999999999.99), -- LINE TOTAL, not unit price
  unique(service_record_id,part_id)
);
create index service_record_parts_part on public.service_record_parts(part_id);

create table public.maintenance_reminders (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid not null references public.vehicles(id) on delete restrict,
  rule_id uuid not null references public.maintenance_rules(id) on delete restrict,
  due_date date,
  due_mileage integer check (due_mileage >= 0),
  status text not null default 'pending' check (status in ('pending','sent','acknowledged','completed','dismissed')),
  sent_timestamp timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (due_date is not null or due_mileage is not null)
);
create unique index reminders_date_cycle on public.maintenance_reminders(vehicle_id,rule_id,due_date) where due_date is not null;
create unique index reminders_mileage_cycle on public.maintenance_reminders(vehicle_id,rule_id,due_mileage) where due_mileage is not null;
create index reminders_due_status on public.maintenance_reminders(status,due_date);
create index reminders_rule on public.maintenance_reminders(rule_id);

create table public.retention_followups (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid not null references public.vehicles(id) on delete restrict,
  assigned_to uuid references public.profiles(id) on delete restrict,
  followup_type text not null check (followup_type in ('service_due','inactive_customer','promotion','other')),
  notes text not null default '', -- workshop-internal
  status text not null default 'open' check (status in ('open','contacted','resolved','dismissed')),
  followup_date date not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index followups_vehicle on public.retention_followups(vehicle_id);
create index followups_assignee on public.retention_followups(assigned_to);
create index followups_date_status on public.retention_followups(status,followup_date);

create table public.promotions (
  id uuid primary key default gen_random_uuid(),
  title text not null check (length(trim(title)) between 1 and 160),
  description text not null default '',
  start_date date not null,
  end_date date not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (end_date >= start_date)
);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles(id) on delete restrict,
  reminder_id uuid references public.maintenance_reminders(id) on delete restrict,
  appointment_id uuid references public.appointments(id) on delete restrict,
  promotion_id uuid references public.promotions(id) on delete restrict,
  type text not null check (type in ('maintenance','appointment','promotion','health','general')),
  message text not null check (length(trim(message)) between 1 and 4000),
  is_read boolean not null default false,
  read_at timestamptz,
  created_at timestamptz not null default now()
);
create index notifications_customer_date on public.notifications(customer_id,created_at desc);
create index notifications_unread on public.notifications(customer_id) where not is_read;
create unique index notifications_reminder_once on public.notifications(reminder_id) where reminder_id is not null;
create index notifications_appointment on public.notifications(appointment_id);
create index notifications_promotion on public.notifications(promotion_id);

create table public.loyalty_transactions (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles(id) on delete restrict,
  service_record_id uuid references public.service_records(id) on delete restrict,
  points integer not null check (points <> 0),
  transaction_type text not null check (transaction_type in ('earned','redeemed','adjustment','referral')),
  description text not null default '',
  created_at timestamptz not null default now(),
  check ((transaction_type in ('earned','referral') and points > 0) or (transaction_type='redeemed' and points < 0) or transaction_type='adjustment')
);
create index loyalty_customer on public.loyalty_transactions(customer_id,created_at desc);
create unique index loyalty_service_reward_once on public.loyalty_transactions(service_record_id) where transaction_type='earned' and service_record_id is not null;

create table public.knowledge_articles (
  id uuid primary key default gen_random_uuid(),
  created_by uuid not null default auth.uid() references public.profiles(id) on delete restrict,
  title text not null check (length(trim(title)) between 1 and 200),
  content text not null check (length(trim(content)) > 0),
  approval_status text not null default 'draft' check (approval_status in ('draft','pending','approved','rejected','archived')),
  reviewed_by uuid references public.profiles(id) on delete restrict,
  reviewed_at timestamptz,
  source_reference text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (approval_status <> 'approved' or (reviewed_by is not null and reviewed_at is not null))
);
create index articles_creator on public.knowledge_articles(created_by);
create index articles_reviewer on public.knowledge_articles(reviewed_by);
create index articles_approval on public.knowledge_articles(approval_status);

create table public.ai_conversations (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null default auth.uid() references public.profiles(id) on delete restrict,
  title text not null default 'Maintenance question',
  created_at timestamptz not null default now()
);
create index conversations_customer on public.ai_conversations(customer_id,created_at desc);

create table public.ai_messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.ai_conversations(id) on delete restrict,
  sender_role text not null check (sender_role in ('user','assistant','system')),
  content text not null check (length(trim(content)) between 1 and 16000),
  disclaimer text,
  created_at timestamptz not null default now(),
  check (sender_role <> 'assistant' or (disclaimer is not null and length(trim(disclaimer)) > 0))
);
create index ai_messages_conversation on public.ai_messages(conversation_id,created_at);

create table private.audit_log (
  id bigint generated always as identity primary key,
  table_name text not null,
  row_id uuid not null,
  operation text not null,
  actor_id uuid,
  changed_at timestamptz not null default now(),
  old_data jsonb,
  new_data jsonb
);
revoke all on all tables in schema private from public,anon,authenticated;
alter table private.audit_log enable row level security;

-- Stored account roles, never editable JWT user_metadata, determine authorization.
create function private.app_role() returns text language sql stable security definer set search_path = '' as $$
  select p.role from public.profiles p where p.id = (select auth.uid());
$$;
create function private.is_workshop() returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce(private.app_role() in ('staff','mechanic','admin'),false);
$$;
create function private.is_admin() returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce(private.app_role()='admin',false);
$$;
create function private.owns_vehicle(vehicle uuid) returns boolean language sql stable security definer set search_path = '' as $$
  select exists(select 1 from public.vehicles v where v.id=vehicle and v.customer_id=(select auth.uid()));
$$;
create function private.touch_updated_at() returns trigger language plpgsql set search_path = '' as $$
begin new.updated_at=now(); return new; end; $$;
create function private.audit_change() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into private.audit_log(table_name,row_id,operation,actor_id,old_data,new_data)
  values(tg_table_name,coalesce(new.id,old.id),tg_op,auth.uid(),case when tg_op <> 'INSERT' then to_jsonb(old) end,case when tg_op <> 'DELETE' then to_jsonb(new) end);
  return coalesce(new,old);
end; $$;

create function private.create_profile() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles(id,full_name) values(new.id,left(coalesce(new.raw_user_meta_data->>'full_name',''),160));
  return new;
end; $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function private.create_profile();
-- Also handle projects where authentication users were created before this migration.
insert into public.profiles(id,full_name)
  select id,left(coalesce(raw_user_meta_data->>'full_name',''),160) from auth.users on conflict(id) do nothing;

create function private.guard_vehicle() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  new.vehicle_number=upper(trim(new.vehicle_number));
  if not exists(select 1 from public.profiles where id=new.customer_id and role='customer') then
    raise exception 'Vehicle owner must be a customer';
  end if;
  if tg_op='UPDATE' then
    if new.customer_id is distinct from old.customer_id then raise exception 'Ownership transfer requires a separately reviewed migration'; end if;
    if new.current_mileage < old.current_mileage then raise exception 'Mileage cannot decrease; contact an administrator for a recorded correction'; end if;
  end if;
  return new;
end; $$;
create trigger vehicles_guard before insert or update on public.vehicles for each row execute function private.guard_vehicle();
create function private.log_mileage() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op='INSERT' or new.current_mileage is distinct from old.current_mileage then
    insert into public.vehicle_mileage_logs(vehicle_id,mileage,recorded_by,source)
    values(new.id,new.current_mileage,auth.uid(),case when current_setting('app.mileage_source',true)='service' then 'service' else 'manual' end);
  end if;
  return new;
end; $$;
create trigger vehicle_mileage after insert or update on public.vehicles for each row execute function private.log_mileage();

create function private.guard_appointment() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op='INSERT' then
    if new.scheduled_date <= now() then raise exception 'Book a future appointment'; end if;
    if new.status <> 'pending' then raise exception 'New bookings must be pending'; end if;
  else
    if new.vehicle_id <> old.vehicle_id or new.requested_by <> old.requested_by then raise exception 'Booking vehicle and requester cannot change'; end if;
    if old.status in ('completed','cancelled','rejected') then raise exception 'Terminal appointments cannot be changed'; end if;
    if new.scheduled_date is distinct from old.scheduled_date and new.scheduled_date <= now() then raise exception 'Reschedule to a future time'; end if;
    if new.status <> old.status and not (
      (old.status='pending' and new.status in ('approved','rescheduled','rejected','cancelled')) or
      (old.status in ('approved','rescheduled') and new.status in ('approved','rescheduled','in_progress','completed','cancelled','rejected')) or
      (old.status='in_progress' and new.status in ('completed','cancelled'))
    ) then raise exception 'Invalid appointment status transition'; end if;
    if new.status='completed' and not exists(select 1 from public.service_records where appointment_id=new.id) then
      raise exception 'Record completed servicing before completing the appointment';
    end if;
  end if;
  if not exists(select 1 from public.vehicles where id=new.vehicle_id and archived_at is null) then raise exception 'Vehicle is archived or missing'; end if;
  if not exists(select 1 from public.service_types where id=new.service_type_id and is_active) then raise exception 'Service type is unavailable'; end if;
  return new;
end; $$;
create trigger appointment_guard before insert or update on public.appointments for each row execute function private.guard_appointment();
create function private.log_appointment() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op='INSERT' then
    insert into public.appointment_status_history(appointment_id,new_status,reason,changed_by) values(new.id,new.status,new.status_reason,auth.uid());
  elsif new.status is distinct from old.status or new.scheduled_date is distinct from old.scheduled_date then
    insert into public.appointment_status_history(appointment_id,old_status,new_status,reason,changed_by) values(new.id,old.status,new.status,new.status_reason,auth.uid());
  end if;
  return new;
end; $$;
create trigger appointment_history after insert or update on public.appointments for each row execute function private.log_appointment();

create function private.guard_service_record() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if not exists(select 1 from public.profiles where id=new.serviced_by and role in ('mechanic','staff','admin')) then raise exception 'Serviced by must be a workshop user'; end if;
  if new.service_date > current_date then raise exception 'Service date cannot be in the future'; end if;
  return new;
end; $$;
create trigger service_record_guard before insert or update on public.service_records for each row execute function private.guard_service_record();

create function private.guard_notification() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.appointment_id is not null and not exists(select 1 from public.appointments a join public.vehicles v on v.id=a.vehicle_id where a.id=new.appointment_id and v.customer_id=new.customer_id) then raise exception 'Appointment notification owner mismatch'; end if;
  if new.reminder_id is not null and not exists(select 1 from public.maintenance_reminders r join public.vehicles v on v.id=r.vehicle_id where r.id=new.reminder_id and v.customer_id=new.customer_id) then raise exception 'Reminder notification owner mismatch'; end if;
  if new.is_read then new.read_at=coalesce(new.read_at,now()); else new.read_at=null; end if;
  return new;
end; $$;
create trigger notification_guard before insert or update on public.notifications for each row execute function private.guard_notification();

create function private.guard_loyalty() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.service_record_id is not null and not exists(select 1 from public.service_records s join public.vehicles v on v.id=s.vehicle_id where s.id=new.service_record_id and v.customer_id=new.customer_id) then raise exception 'Loyalty service owner mismatch'; end if;
  -- Serialize writes for a customer before checking the append-only ledger balance.
  perform 1 from public.profiles where id=new.customer_id and role='customer' for update;
  if not found then raise exception 'Loyalty recipient must be a customer'; end if;
  if coalesce((select sum(points) from public.loyalty_transactions where customer_id=new.customer_id),0)+new.points < 0 then raise exception 'Insufficient loyalty points'; end if;
  return new;
end; $$;
create trigger loyalty_guard before insert on public.loyalty_transactions for each row execute function private.guard_loyalty();

create function private.guard_article() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op='UPDATE' and (new.content is distinct from old.content or new.title is distinct from old.title) then
    new.approval_status='pending'; new.reviewed_by=null; new.reviewed_at=null;
  end if;
  if new.approval_status='approved' then
    if not exists(select 1 from public.profiles where id=new.reviewed_by and role='admin') then raise exception 'Articles require an administrator reviewer'; end if;
  end if;
  return new;
end; $$;
create trigger article_guard before insert or update on public.knowledge_articles for each row execute function private.guard_article();

do $$ declare t text; begin
  foreach t in array array['profiles','vehicles','parts','vehicle_parts','maintenance_rules','service_types','appointments','service_records','maintenance_reminders','retention_followups','promotions','knowledge_articles'] loop
    execute format('create trigger touch_updated_at before update on public.%I for each row execute function private.touch_updated_at()',t);
  end loop;
  foreach t in array array['profiles','vehicles','vehicle_parts','maintenance_rules','appointments','service_records','service_record_parts','retention_followups','knowledge_articles','loyalty_transactions'] loop
    execute format('create trigger audit_changes after insert or update or delete on public.%I for each row execute function private.audit_change()',t);
  end loop;
end $$;


-- SOURCE: 20261224083104_vehicle_maintenance_access_and_workflows.sql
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


-- SOURCE: 20261224083109_vehicle_maintenance_condition_estimates.sql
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


-- SOURCE: 20261224083416_vehicle_maintenance_integrity_indexes.sql
-- Applied and versioned by the connected Supabase migration service.
create index appointment_history_actor on public.appointment_status_history(changed_by);
create index service_records_appointment_vehicle on public.service_records(appointment_id,vehicle_id);
create index mileage_recorded_by on public.vehicle_mileage_logs(recorded_by);


-- SOURCE: ../seed.sql
-- Non-personal catalog data only. Safe to rerun. No passwords or fictional Auth users.
-- Illustrative values: partner workshop must confirm intervals before real use.
insert into public.parts(id,part_name,description) values
('10000000-0000-4000-8000-000000000001','Engine oil','Lubrication service; grade and interval depend on the vehicle.'),
('10000000-0000-4000-8000-000000000002','Oil filter','Replace as appropriate during an oil service.'),
('10000000-0000-4000-8000-000000000003','Brake pads','Condition requires workshop inspection.'),
('10000000-0000-4000-8000-000000000004','Battery','Age and testing help assess condition.'),
('10000000-0000-4000-8000-000000000005','Tyres','Inspect tread depth, pressure, damage and age.'),
('10000000-0000-4000-8000-000000000006','Air filter','Replacement depends on vehicle and driving conditions.'),
('10000000-0000-4000-8000-000000000007','Brake fluid','Follow the manufacturer and workshop recommendation.')
on conflict do nothing;
insert into public.service_types(id,name,description,duration_minutes) values
('20000000-0000-4000-8000-000000000001','General servicing','Routine inspection and servicing.',60),
('20000000-0000-4000-8000-000000000002','Brake inspection','Inspect braking components.',45),
('20000000-0000-4000-8000-000000000003','Battery check','Test battery condition.',30),
('20000000-0000-4000-8000-000000000004','Tyre and alignment check','Inspect tyres and wheel alignment.',60)
on conflict do nothing;
insert into public.maintenance_rules(part_id,interval_type,interval_value,reminder_threshold,guidance) values
('10000000-0000-4000-8000-000000000001','mileage_km',10000,1000,'DEMO only. Confirm with the manufacturer and workshop.'),
('10000000-0000-4000-8000-000000000001','time_months',6,14,'DEMO only. Threshold is in days for a time rule.'),
('10000000-0000-4000-8000-000000000002','mileage_km',10000,1000,'DEMO only. Confirm applicability before production.'),
('10000000-0000-4000-8000-000000000004','time_months',24,14,'DEMO only. An age reminder is not a battery diagnosis.')
on conflict(part_id,interval_type) do nothing;


commit;
