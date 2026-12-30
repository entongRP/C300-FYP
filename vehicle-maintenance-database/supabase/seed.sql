-- Non-personal catalog data only. Safe to rerun. No passwords or fictional Auth users.
-- Illustrative values: partner workshop must confirm intervals before real use.
begin;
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
