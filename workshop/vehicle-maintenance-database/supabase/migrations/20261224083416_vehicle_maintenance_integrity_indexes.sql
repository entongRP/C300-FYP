-- Applied and versioned by the connected Supabase migration service.
begin;
create index appointment_history_actor on public.appointment_status_history(changed_by);
create index service_records_appointment_vehicle on public.service_records(appointment_id,vehicle_id);
create index mileage_recorded_by on public.vehicle_mileage_logs(recorded_by);
commit;
