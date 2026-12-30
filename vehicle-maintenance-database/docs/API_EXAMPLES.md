# App queries and workflow functions

All examples assume `supabase` is a configured supabase-js client with a signed-in user. Check `error` after every request. Substitute real IDs. These are integration examples, not a complete frontend.

```js
const {data: summary, error} = await supabase
  .from('vehicle_service_summary').select('*').eq('vehicle_id', vehicleId).single();
if(error) throw error;

const {data: conditions, error: conditionError} = await supabase
  .from('vehicle_part_condition').select('*').eq('vehicle_id',vehicleId);
if(conditionError) throw conditionError;

const {error: primaryError} = await supabase.rpc('set_primary_vehicle',{p_vehicle_id:vehicleId});
if(primaryError) throw primaryError;
```

## Booking changes

Customers create bookings by inserting into `appointments`; `requested_by` defaults to the signed-in user and initial status is pending. Customers cancel using the RPC; staff approve/reschedule/start work through the management RPC.

```js
await supabase.rpc('cancel_appointment',{
  p_appointment_id: appointmentId, p_reason:'Cannot attend'
});

// Workshop account:
await supabase.rpc('manage_appointment',{
  p_appointment_id: appointmentId, p_status:'approved'
});
await supabase.rpc('manage_appointment',{
  p_appointment_id: appointmentId, p_status:'rescheduled',
  p_scheduled_date:'2027-01-16T11:00:00+08:00',p_reason:'Customer agreed to a later time'
});
```

Terminal statuses are completed, rejected and cancelled. Completed status is set by `complete_service`. Customers cannot cancel past or in-progress appointments. History is readable through `appointment_status_history`; internal administrative edits are also audited.

## Record a completed service

```js
const {data: serviceRecordId,error} = await supabase.rpc('complete_service',{
  p_vehicle_id:vehicleId,
  p_mileage:62000,
  p_total_cost:180.00,
  p_appointment_id:appointmentId, // omit for walk-in
  p_remarks:'Oil and filter replaced.',
  p_parts:[
    {part_id:engineOilPartId,quantity:4,cost:80.00}, // total for this line
    {part_id:oilFilterPartId,quantity:1,cost:20.00}
  ]
});
if(error) throw error;
```

The function uses the signed-in workshop user as technician. The example total includes 80 of labour/other charges. It creates one job, parts lines, new replacement baselines, a mileage log, and a notification, and completes the linked appointment. It also completes open reminders for replaced parts. A validation failure rolls back the entire function. It rejects repeated use of an already-completed appointment; for walk-ins, callers must avoid submitting the same job twice. A client submission/idempotency key can be added later if your UI needs automatic retries for walk-ins.

## Reminders, metrics and points

```js
// Signed-in workshop user, or trusted backend scheduler:
const {data: created,error} = await supabase.rpc('generate_maintenance_reminders');
if(error) throw error;
const metrics = await supabase.rpc('workshop_metrics');
const followups = await supabase.rpc('at_risk_customers',{p_overdue_days:30});

// A customer reads their own notification centre and marks a message read:
await supabase.from('notifications').select('*').order('created_at',{ascending:false});
await supabase.from('notifications').update({is_read:true}).eq('id',notificationId);
await supabase.from('loyalty_balances').select('*');
```

No ledger entries means a zero balance in the UI; the balance view returns no row until a transaction exists. Admins add ledger entries; never let a customer choose earned points or write their own ledger entry.

## AI storage

```js
const {data: conversation,error} = await supabase.from('ai_conversations')
  .insert({title:'Battery question'}).select().single();
if(error) throw error;
await supabase.from('ai_messages').insert({
  conversation_id:conversation.id,sender_role:'user',content:'How can I check my battery?'
});
```

The trusted AI endpoint must authenticate the requester, confirm they own the conversation, read only approved knowledge, invoke the model and insert the assistant reply server-side with a nonempty `disclaimer` such as `General guidance only; this does not replace a professional inspection.` A nonempty column is a storage guard, not a test that the actual advice is correct or safe. Customer clients cannot insert assistant/system messages. Avoid exposing arbitrary service-key queries in a public endpoint.
