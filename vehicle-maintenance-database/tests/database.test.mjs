// Tests the migrations, access rules and workflows on a temporary in-memory database.
// The tests run in order and build on each other's data, so the first failure stops the run.
// Each run also rewrites docs/DATA_DICTIONARY.md, docs/VALIDATION.md and test-results.json.
import { PGlite } from '@electric-sql/pglite';
import { readFile, readdir, writeFile, mkdir } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';
import assert from 'node:assert/strict';
import { bootstrap } from './bootstrap.mjs';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const db = new PGlite();
const results = [];

// ---------- Helpers ----------
// Runs one check, records the result and rethrows any failure.
async function test(name, fn) {
  try {
    await fn();
    results.push({ name, status: 'PASS' });
    console.log('PASS ' + name);
  } catch (e) {
    results.push({ name, status: 'FAIL', error: e.message });
    console.error('FAIL ' + name + ': ' + e.message);
    throw e;
  }
}

// Returns all rows.
async function query(sql, args = []) {
  return (await db.query(sql, args)).rows;
}

// Returns the first column of the first row.
async function scalar(sql, args = []) {
  return Object.values((await query(sql, args))[0])[0];
}

// Passes only if the call fails with an error matching the pattern.
async function denied(fn, pattern) {
  await assert.rejects(fn, pattern);
}

// ---------- Test data ----------
// Fixed IDs for the test users.
const customer = '30000000-0000-4000-8000-000000000001';
const other = '30000000-0000-4000-8000-000000000002';
const staff = '30000000-0000-4000-8000-000000000003';
const admin = '30000000-0000-4000-8000-000000000004';
const mechanic = '30000000-0000-4000-8000-000000000005';
// These IDs come from supabase/seed.sql.
const oil = '10000000-0000-4000-8000-000000000001';
const type = '20000000-0000-4000-8000-000000000001';

// Set by earlier tests and used by later ones.
let vehicle, otherVehicle, appointment, job, conversation, notification;

// Acts as a signed-in user, so row-level security applies as it does in the app.
async function asUser(id, role = 'authenticated') {
  await db.exec('reset role');
  await query(
    "select set_config('request.jwt.claim.sub',$1,false),set_config('request.jwt.claim.role',$2,false)",
    [id, role],
  );
  await db.exec('set role ' + role);
}

// Goes back to the database owner, who is not limited by row-level security.
async function owner() {
  await db.exec('reset role');
  await query(
    "select set_config('request.jwt.claim.sub','',false),set_config('request.jwt.claim.role','',false)",
  );
}

try {
  // ---------- Installation and schema ----------
  await bootstrap(db);
  const migrations = (await readdir(path.join(root, 'supabase/migrations')))
    .filter((x) => x.endsWith('.sql'))
    .sort();
  await test('All migrations execute on PostgreSQL', async () => {
    for (const f of migrations)
      await db.exec(await readFile(path.join(root, 'supabase/migrations', f), 'utf8'));
  });
  await test('Single-file installer succeeds on a fresh database', async () => {
    const fresh = new PGlite();
    try {
      await bootstrap(fresh);
      await fresh.exec(await readFile(path.join(root, 'INSTALL.sql'), 'utf8'));
      const rows = (await fresh.query("select tablename from pg_tables where schemaname='public'"))
        .rows;
      assert.equal(rows.length, 19);
    } finally {
      await fresh.close();
    }
  });
  await test('Reference seed is repeatable', async () => {
    const seed = await readFile(path.join(root, 'supabase/seed.sql'), 'utf8');
    await db.exec(seed);
    await db.exec(seed);
    assert.equal(Number(await scalar('select count(*) from public.parts')), 7);
  });
  await test('Every public table has RLS enabled', async () => {
    const rows = await query(
      "select relname from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and relkind='r' and not relrowsecurity",
    );
    assert.deepEqual(rows, []);
  });
  await test('API schema has no security-definer functions', async () => {
    assert.equal(
      Number(
        await scalar(
          "select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.prosecdef",
        ),
      ),
      0,
    );
  });
  await test('Anonymous role has no default-grant access to application views', async () => {
    for (const name of [
      'vehicle_service_summary',
      'loyalty_balances',
      'vehicle_part_condition',
      'vehicle_health_estimate',
    ])
      assert.equal(
        await scalar("select has_table_privilege('anon',$1,'SELECT')", ['public.' + name]),
        false,
      );
  });

  // ---------- Accounts and vehicles ----------
  await test('Signup creates customer profile and ignores metadata role', async () => {
    for (const [id, name] of [
      [customer, 'Demo customer A'],
      [other, 'Demo customer B'],
      [staff, 'Demo advisor'],
      [admin, 'Demo administrator'],
      [mechanic, 'Demo mechanic'],
    ]) {
      await query('insert into auth.users(id,email,raw_user_meta_data) values($1,$2,$3)', [
        id,
        id + '@example.invalid',
        JSON.stringify({ full_name: name, role: 'admin' }),
      ]);
    }
    assert.equal(
      await scalar('select role from public.profiles where id=$1', [customer]),
      'customer',
    );
    await query("update public.profiles set role='staff' where id=$1", [staff]);
    await query("update public.profiles set role='admin' where id=$1", [admin]);
    await query("update public.profiles set role='mechanic' where id=$1", [mechanic]);
  });
  await asUser(customer);
  await test('Customers see their own profile only', async () =>
    assert.equal((await query('select * from public.profiles')).length, 1));
  await test('Customers cannot promote themselves', async () =>
    denied(
      () => query("update public.profiles set role='admin' where id=$1", [customer]),
      /permission denied/,
    ));
  await test('Customer can edit own contact details', async () => {
    await query("update public.profiles set phone='DEMO' where id=$1", [customer]);
  });
  await test('Customer can register and edit their vehicle', async () => {
    vehicle = await scalar(
      "insert into public.vehicles(customer_id,vehicle_number,brand,model,manufacture_year,current_mileage,is_primary) values($1,'demo001','Toyota','Corolla',2020,50000,true) returning id",
      [customer],
    );
    assert.equal(
      await scalar('select vehicle_number from public.vehicles where id=$1', [vehicle]),
      'DEMO001',
    );
    await query('update public.vehicles set current_mileage=51000 where id=$1', [vehicle]);
  });
  await test('Mileage cannot decrease', async () =>
    denied(
      () => query('update public.vehicles set current_mileage=1 where id=$1', [vehicle]),
      /cannot decrease/,
    ));
  await test('Mileage edits create history', async () =>
    assert.equal(
      Number(
        await scalar('select count(*) from public.vehicle_mileage_logs where vehicle_id=$1', [
          vehicle,
        ]),
      ),
      2,
    ));
  await test('Only one primary vehicle is allowed', async () =>
    denied(
      () =>
        query(
          "insert into public.vehicles(customer_id,vehicle_number,brand,model,manufacture_year,is_primary) values($1,'DEMO002','Toyota','Yaris',2021,true)",
          [customer],
        ),
      /duplicate key/,
    ));
  await test('Customers cannot create vehicles for other customers', async () =>
    denied(
      () =>
        query(
          "insert into public.vehicles(customer_id,vehicle_number,brand,model,manufacture_year) values($1,'DEMO003','Toyota','Yaris',2021)",
          [other],
        ),
      /row-level security/,
    ));
  await asUser(other);
  otherVehicle = await scalar(
    "insert into public.vehicles(customer_id,vehicle_number,brand,model,manufacture_year) values($1,'OTHER001','Honda','Civic',2021) returning id",
    [other],
  );
  await test('Other customers cannot read or update a vehicle', async () => {
    assert.equal((await query('select * from public.vehicles where id=$1', [vehicle])).length, 0);
    assert.equal(
      (
        await query('update public.vehicles set current_mileage=99999 where id=$1 returning id', [
          vehicle,
        ])
      ).length,
      0,
    );
  });
  await asUser(customer);

  // ---------- Bookings and customer limits ----------
  await test('Customers can book a future appointment', async () => {
    appointment = await scalar(
      "insert into public.appointments(vehicle_id,service_type_id,scheduled_date) values($1,$2,now()+interval '3 days') returning id",
      [vehicle, type],
    );
  });
  await test('Past appointments are rejected', async () =>
    denied(
      () =>
        query(
          "insert into public.appointments(vehicle_id,service_type_id,scheduled_date) values($1,$2,now()-interval '1 day')",
          [vehicle, type],
        ),
      /future appointment/,
    ));
  await test('Customers cannot book another owner vehicle', async () =>
    denied(
      () =>
        query(
          "insert into public.appointments(vehicle_id,service_type_id,scheduled_date) values($1,$2,now()+interval '1 day')",
          [otherVehicle, type],
        ),
      /row-level security/,
    ));
  await test('Customers cannot approve bookings', async () =>
    denied(
      () => query('select public.manage_appointment($1,$2)', [appointment, 'approved']),
      /Workshop access/,
    ));
  await test('Customers cannot insert service records', async () =>
    denied(
      () =>
        query(
          'insert into public.service_records(vehicle_id,serviced_by,mileage) values($1,$2,51000)',
          [vehicle, customer],
        ),
      /permission denied/,
    ));
  await test('Customers cannot grant loyalty points', async () =>
    denied(
      () =>
        query(
          "insert into public.loyalty_transactions(customer_id,points,transaction_type) values($1,100,'earned')",
          [customer],
        ),
      /row-level security/,
    ));

  // ---------- Private AI conversations ----------
  await test('Customers can start a private AI conversation', async () => {
    conversation = await scalar(
      'insert into public.ai_conversations(customer_id) values($1) returning id',
      [customer],
    );
  });
  await test('Customers can add user messages', async () => {
    await query(
      "insert into public.ai_messages(conversation_id,sender_role,content) values($1,'user','When should I check my battery?')",
      [conversation],
    );
  });
  await test('Customers cannot forge assistant messages', async () =>
    denied(
      () =>
        query(
          "insert into public.ai_messages(conversation_id,sender_role,content,disclaimer) values($1,'assistant','Forged reply','Demo disclaimer')",
          [conversation],
        ),
      /row-level security/,
    ));
  await asUser(other);
  await test('Other customers cannot read or write an AI conversation', async () => {
    assert.equal(
      (await query('select * from public.ai_messages where conversation_id=$1', [conversation]))
        .length,
      0,
    );
    await denied(
      () =>
        query(
          "insert into public.ai_messages(conversation_id,sender_role,content) values($1,'user','intrusion')",
          [conversation],
        ),
      /row-level security/,
    );
  });

  // ---------- Workshop access and servicing ----------
  await asUser(staff);
  await test('Workshop staff can see customer vehicles', async () =>
    assert.equal((await query('select * from public.vehicles')).length, 2));
  await test('Workshop staff cannot read private AI chats', async () =>
    assert.equal((await query('select * from public.ai_messages')).length, 0));
  await test('Staff cannot modify maintenance rules', async () =>
    assert.equal(
      (await query('update public.maintenance_rules set interval_value=1 returning id')).length,
      0,
    ));
  await test('Staff can approve a booking and produce history', async () => {
    await query('select public.manage_appointment($1,$2)', [appointment, 'approved']);
    assert.equal(
      Number(
        await scalar(
          'select count(*) from public.appointment_status_history where appointment_id=$1',
          [appointment],
        ),
      ),
      2,
    );
  });
  await test('Service completion rejects an underpriced parts total and rolls back', async () => {
    await denied(
      () =>
        query('select public.complete_service($1,52000,1,$2,null,current_date,$3,$4::jsonb)', [
          vehicle,
          appointment,
          'Demo',
          JSON.stringify([{ part_id: oil, quantity: 1, cost: 50 }]),
        ]),
      /Total must cover/,
    );
    assert.equal(Number(await scalar('select count(*) from public.service_records')), 0);
    assert.equal(
      await scalar('select status from public.appointments where id=$1', [appointment]),
      'approved',
    );
  });
  await test('Service completion is atomic and updates mileage, parts and booking', async () => {
    job = await scalar(
      'select public.complete_service($1,52000,120,$2,null,current_date,$3,$4::jsonb)',
      [
        vehicle,
        appointment,
        'Demo oil replacement',
        JSON.stringify([{ part_id: oil, quantity: 1, cost: 50 }]),
      ],
    );
    assert.equal(
      await scalar('select status from public.appointments where id=$1', [appointment]),
      'completed',
    );
    assert.equal(
      await scalar('select current_mileage from public.vehicles where id=$1', [vehicle]),
      52000,
    );
    assert.equal(
      await scalar('select condition_status from public.vehicle_parts where vehicle_id=$1', [
        vehicle,
      ]),
      'good',
    );
    assert.equal(
      await scalar(
        'select source from public.vehicle_mileage_logs where vehicle_id=$1 and mileage=52000',
        [vehicle],
      ),
      'service',
    );
  });
  await test('A completed appointment cannot create a second job', async () =>
    denied(
      () => query('select public.complete_service($1,52000,120,$2)', [vehicle, appointment]),
      /Appointment must be approved/,
    ));
  await test('Malformed parts abort the whole completion', async () => {
    await denied(
      () =>
        query('select public.complete_service($1,53000,120,null,$2,current_date,$3,$4::jsonb)', [
          vehicle,
          type,
          'bad part',
          JSON.stringify([{ part_id: oil, quantity: -1, cost: 50 }]),
        ]),
      /check constraint/,
    );
    assert.equal(
      await scalar('select current_mileage from public.vehicles where id=$1', [vehicle]),
      52000,
    );
    assert.equal(Number(await scalar('select count(*) from public.service_records')), 1);
  });

  // ---------- Reminders and notifications ----------
  // Enough mileage to make the oil change due.
  await query('update public.vehicles set current_mileage=61500 where id=$1', [vehicle]);
  await test('Mileage threshold generates reminders once', async () => {
    assert.equal(await scalar('select public.generate_maintenance_reminders()'), 1);
    assert.equal(await scalar('select public.generate_maintenance_reminders()'), 0);
    assert.equal(
      Number(await scalar("select count(*) from public.notifications where type='maintenance'")),
      1,
    );
  });
  await test('Time thresholds generate separate due cycles once', async () => {
    await query(
      "update public.vehicle_parts set last_replaced_date=current_date-interval '7 months' where vehicle_id=$1",
      [vehicle],
    );
    assert.equal(await scalar('select public.generate_maintenance_reminders()'), 1);
    assert.equal(await scalar('select public.generate_maintenance_reminders()'), 0);
  });
  await test('Notification links must match their customer', async () =>
    denied(
      () =>
        query(
          "insert into public.notifications(customer_id,appointment_id,type,message) values($1,$2,'appointment','Mismatch')",
          [other, appointment],
        ),
      /owner mismatch/,
    ));
  await query(
    "insert into public.retention_followups(vehicle_id,followup_type,followup_date,notes) values($1,'service_due',current_date,'Internal test notes')",
    [vehicle],
  );
  await test('Workshop dashboard metrics execute', async () =>
    assert.equal(typeof (await scalar('select public.workshop_metrics()')), 'object'));
  await asUser(customer);
  await test('Customers can read their completed service history', async () =>
    assert.equal((await query('select * from public.service_records')).length, 1));
  await test('Customers cannot read internal retention notes', async () =>
    assert.equal((await query('select * from public.retention_followups')).length, 0));
  await test('Customers can mark notifications read, without rewriting text', async () => {
    notification = await scalar('select id from public.notifications limit 1');
    await query('update public.notifications set is_read=true where id=$1', [notification]);
    assert.ok(await scalar('select read_at from public.notifications where id=$1', [notification]));
    await denied(
      () => query("update public.notifications set message='rewrite' where id=$1", [notification]),
      /permission denied/,
    );
  });
  await test('Customers cannot run workshop analytics or reminder generation', async () => {
    await denied(() => query('select public.workshop_metrics()'), /Workshop access/);
    await denied(() => query('select public.generate_maintenance_reminders()'), /access required/);
  });
  await test('Summary views preserve customer row isolation', async () =>
    assert.equal((await query('select * from public.vehicle_service_summary')).length, 1));

  // ---------- Knowledge articles and loyalty points ----------
  await asUser(admin);
  let article;
  await test('Admin can approve knowledge with reviewer attribution', async () => {
    article = await scalar(
      "insert into public.knowledge_articles(title,content,approval_status,reviewed_by,reviewed_at) values('Demo FAQ','Book a professional inspection.','approved',$1,now()) returning id",
      [admin],
    );
  });
  await test('Changing approved knowledge requires another review', async () => {
    await query("update public.knowledge_articles set content='Updated demo advice.' where id=$1", [
      article,
    ]);
    assert.equal(
      await scalar('select approval_status from public.knowledge_articles where id=$1', [article]),
      'pending',
    );
  });
  await test('Admin can award service points once', async () => {
    await query(
      "insert into public.loyalty_transactions(customer_id,service_record_id,points,transaction_type) values($1,$2,100,'earned')",
      [customer, job],
    );
    await denied(
      () =>
        query(
          "insert into public.loyalty_transactions(customer_id,service_record_id,points,transaction_type) values($1,$2,100,'earned')",
          [customer, job],
        ),
      /duplicate key/,
    );
  });
  await test('Redemptions cannot make the points balance negative', async () =>
    denied(
      () =>
        query(
          "insert into public.loyalty_transactions(customer_id,points,transaction_type) values($1,-101,'redeemed')",
          [customer],
        ),
      /Insufficient loyalty/,
    ));
  await test('Loyalty ledger cannot be rewritten through the app', async () =>
    denied(() => query('update public.loyalty_transactions set points=999'), /permission denied/));

  // ---------- Access by other roles ----------
  await asUser(other);
  await test('Other customers cannot see service, reminder, notification or reward data', async () => {
    for (const t of [
      'service_records',
      'service_record_parts',
      'maintenance_reminders',
      'notifications',
      'loyalty_transactions',
      'loyalty_balances',
    ])
      assert.equal((await query('select * from public.' + t)).length, 0, t);
  });
  await asUser(mechanic);
  await test('Mechanic has workshop access', async () =>
    assert.equal((await query('select * from public.vehicles')).length, 2));
  await test('Workshop users cannot access private audit rows', async () =>
    denied(() => query('select * from private.audit_log'), /permission denied/));
  await asUser('', 'anon');
  await test('Anonymous users have no table or workflow access', async () => {
    await denied(() => query('select * from public.vehicles'), /permission denied/);
    await denied(
      () => query('select public.generate_maintenance_reminders()'),
      /permission denied/,
    );
  });
  await asUser('', 'service_role');
  await test('Trusted scheduler can run reminder generation', async () =>
    assert.equal(await scalar('select public.generate_maintenance_reminders()'), 0));

  // ---------- Data integrity and audit ----------
  await owner();
  await test('Foreign keys prevent mismatched vehicle / appointment linkage', async () => {
    const unused = await scalar(
      "insert into public.appointments(vehicle_id,service_type_id,requested_by,scheduled_date) values($1,$2,$3,now()+interval '6 days') returning id",
      [vehicle, type, customer],
    );
    await denied(
      () =>
        query(
          'insert into public.service_records(vehicle_id,appointment_id,serviced_by,mileage) values($1,$2,$3,0)',
          [otherVehicle, unused, staff],
        ),
      /foreign key constraint/,
    );
  });
  await test('Assistant messages require a disclaimer even for backend inserts', async () =>
    denied(
      () =>
        query(
          "insert into public.ai_messages(conversation_id,sender_role,content) values($1,'assistant','Demo reply')",
          [conversation],
        ),
      /check constraint/,
    ));
  await test('Append-only audit contains servicing and role changes', async () => {
    assert.ok(
      Number(
        await scalar("select count(*) from private.audit_log where table_name='service_records'"),
      ) > 0,
    );
    assert.ok(
      Number(
        await scalar(
          "select count(*) from private.audit_log where table_name='profiles' and operation='UPDATE'",
        ),
      ) > 0,
    );
  });
  await test('Nonfinite service amounts are rejected', async () =>
    denied(
      () =>
        query(
          "insert into public.service_records(vehicle_id,serviced_by,mileage,total_cost) values($1,$2,61500,'NaN'::numeric)",
          [vehicle, staff],
        ),
      /check constraint/,
    ));

  // ---------- Condition estimates and customer actions ----------
  await asUser(customer);
  await test('Part condition view calculates time and mileage warnings', async () => {
    assert.equal(
      await scalar(
        'select estimated_condition from public.vehicle_part_condition where vehicle_id=$1',
        [vehicle],
      ),
      'replace_soon',
    );
    assert.equal(
      await scalar(
        'select estimated_health_score from public.vehicle_health_estimate where vehicle_id=$1',
        [vehicle],
      ),
      20,
    );
  });
  await test('Condition views preserve ownership isolation', async () =>
    assert.equal(
      (
        await query('select * from public.vehicle_part_condition where vehicle_id=$1', [
          otherVehicle,
        ])
      ).length,
      0,
    ));
  await test('Primary vehicle switch is atomic', async () => {
    const extra = await scalar(
      "insert into public.vehicles(customer_id,vehicle_number,brand,model,manufacture_year) values($1,'PRIMARY2','Toyota','Yaris',2021) returning id",
      [customer],
    );
    await query('select public.set_primary_vehicle($1)', [extra]);
    assert.equal(
      await scalar('select is_primary from public.vehicles where id=$1', [vehicle]),
      false,
    );
    assert.equal(await scalar('select is_primary from public.vehicles where id=$1', [extra]), true);
  });
  await test('Customer can cancel an eligible own appointment', async () => {
    const cancellable = await scalar(
      "insert into public.appointments(vehicle_id,service_type_id,scheduled_date) values($1,$2,now()+interval '9 days') returning id",
      [vehicle, type],
    );
    await query('select public.cancel_appointment($1,$2)', [cancellable, 'Demo cancellation']);
    assert.equal(
      await scalar('select status from public.appointments where id=$1', [cancellable]),
      'cancelled',
    );
  });
  await test('Customer cannot switch another owner primary or read risk list', async () => {
    await denied(
      () => query('select public.set_primary_vehicle($1)', [otherVehicle]),
      /Vehicle unavailable/,
    );
    await denied(() => query('select * from public.at_risk_customers()'), /Workshop access/);
  });
  await asUser(staff);
  await test('Workshop risk list finds overdue vehicles', async () =>
    assert.equal((await query('select * from public.at_risk_customers()')).length, 1));
  await owner();

  // ---------- Generated documents ----------
  // Data dictionary comes directly from the executable schema.
  const columns = await query(
    `select table_name,column_name,data_type,is_nullable,column_default from information_schema.columns where table_schema='public' order by table_name,ordinal_position`,
  );
  let md =
    '# Data dictionary\n\nGenerated from the tested schema. UUID identifiers are generated automatically except profiles.id, which comes from Supabase Auth. All mileage is kilometres; timestamps have time zones.\n';
  for (const table of [...new Set(columns.map((x) => x.table_name))]) {
    md +=
      '\n## ' +
      table +
      '\n\n| Column | PostgreSQL type | Nullable | Default |\n|---|---|---|---|\n';
    for (const c of columns.filter((x) => x.table_name === table))
      md += `| ${c.column_name} | ${c.data_type} | ${c.is_nullable} | ${(c.column_default ?? '—').replaceAll('|', '\\|')} |\n`;
  }
  await mkdir(path.join(root, 'docs'), { recursive: true });
  await writeFile(path.join(root, 'docs/DATA_DICTIONARY.md'), md);
  console.log(`\n${results.length} database checks passed.`);
} finally {
  // Save the results even if a test failed.
  const runAt = new Date().toISOString();
  await writeFile(
    path.join(root, 'test-results.json'),
    JSON.stringify(
      {
        engine: 'PGlite PostgreSQL WASM; test-only Supabase Auth adapter',
        run_at: runAt,
        checks: results,
      },
      null,
      2,
    ),
  );
  await writeFile(
    path.join(root, 'docs/VALIDATION.md'),
    '# Database validation\n\nRun: ' +
      runAt +
      '\n\nEngine: PGlite PostgreSQL WASM with a test-only Supabase Auth adapter. All migrations and the assembled installer are executed on fresh databases.\n\n' +
      results.filter((x) => x.status === 'PASS').length +
      ' / ' +
      results.length +
      ' checks passed.\n\n| Result | Check |\n|---|---|\n' +
      results.map((x) => '| ' + x.status + ' | ' + x.name + ' |').join('\n') +
      '\n\nNot verified here: hosted Supabase Auth/email, live REST API behavior, organization membership, scheduled jobs, concurrent multi-session workloads or off-site backup restoration. Those checks require your hosted project and deployment setup.\n',
  );
  await db.close();
}
