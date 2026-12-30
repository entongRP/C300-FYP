-- Initial schema. Apply once to a new Supabase project; use new migrations for changes.
begin;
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
commit;
