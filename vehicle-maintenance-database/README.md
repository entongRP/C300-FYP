# Smart Vehicle Maintenance database

An editable, shareable Supabase/PostgreSQL database for your FYP, based on the supplied ERD, feature document, proposal and vehicle use cases. The package contains 19 application tables, protected customer/workshop access, application workflows, reference catalogs, an editable ERD, and recovery instructions.

Open [START-HERE.html](START-HERE.html) for the visual setup guide and searchable table reference. The original supplied diagram is preserved as [SOURCE-ERD.png](docs/SOURCE-ERD.png).

**Status: deployed.** Your separate **Smart Vehicle Maintenance FYP** project is live in Singapore under **quinns25's Org**. [Open the live Table Editor](https://supabase.com/dashboard/project/fjajtlrkzhkonfjsziny/editor) to edit rows, or [manage organization members](https://supabase.com/dashboard/org/gjroyzijcazzajypzcbe/team) to share access. No personal data was imported. See [deployment details](docs/DEPLOYMENT.md).

## Installation instructions for a new copy

Your current project is already installed. These steps are only for creating another copy; **do not rerun INSTALL.sql on the live project**.

1. Create a Supabase account at [supabase.com](https://supabase.com/dashboard). Create an organization owned by your team, then a new project. Choose a region suitable for your team, such as Singapore if available. Keep the database password in your password manager.
2. In that **new, empty project**, open **SQL Editor**, create a query, paste the entire [INSTALL.sql](INSTALL.sql), and run it once. It creates all tables, policies, functions, views and reference catalogs in a transaction. Do not paste it into an existing application database without reviewing conflicts.
3. Open **Table Editor**. You can view and edit your rows there. The hosted database persists independently of your laptop. `auth.users` is Supabase's existing authentication table; do not create a second password table.
4. Create your first app account using your app's Supabase signup or Dashboard **Authentication → Users → Add user**. Edit the email in [bootstrap-admin.sql](sql/bootstrap-admin.sql) and run it in SQL Editor to make that account an app administrator. Ordinary signups always become customers.
5. Invite teammates through the organization's member settings. Give them the least platform access they need. Share the project with those members; share schema files through a private Git repository. Never share your own login, database password or secret key.
6. Run [verification.sql](sql/verification.sql). You should see 19 tables with RLS enabled, 7 parts, 4 service types and 4 illustrative rules. Review the maintenance rules with your workshop before using real customer data.

Official instructions: [Table Editor](https://supabase.com/docs/guides/database/tables), [team roles](https://supabase.com/docs/guides/platform/access-control), [user profiles](https://supabase.com/docs/guides/auth/managing-user-data).

## Where to edit things

| What you want to change | Where |
|---|---|
| Vehicle, customer, booking or service rows | Supabase Table Editor; normal app workflows should use the functions below |
| Parts and available services | `parts` and `service_types`; set `is_active=false` to retire an item |
| Service intervals | `maintenance_rules`; kilometres or months, with the threshold units documented below |
| Parts condition | `vehicle_parts`; read the estimates from `vehicle_part_condition` |
| App user roles | Trusted SQL Editor update to `profiles.role`; app clients cannot change roles |
| Columns, tables or access rules | Add a new migration in `supabase/migrations`; retain older migrations |
| Diagram | [ERD.mmd](docs/ERD.mmd), editable Mermaid text |
| Column definitions | [Data dictionary](docs/DATA_DICTIONARY.md) |

The Table Editor runs with project privileges. It can bypass app restrictions, so use the atomic `complete_service` function for servicing and the app functions for booking changes. Direct row edits do not automatically carry out all workflow side effects.

## Application connection

After cloning this repository, copy `.env.example` to `.env` and fill in the project's URL and **publishable key** from the Dashboard. The local `.env` is excluded from Git. Use the same Supabase project in the mobile app and workshop website. Generated TypeScript types are in `types/database.types.ts`. Supabase provides the database REST API and Auth; the client library sends the signed-in user's identity for RLS.

```js
// Using @supabase/supabase-js in your app after the user signs in:
const { data, error } = await supabase.from('vehicles').select('*');
// Customer A receives their own vehicles. Workshop accounts see workshop vehicles.
if (error) throw error;

const { error: bookingError } = await supabase.from('appointments').insert({
  vehicle_id: vehicleId,
  service_type_id: serviceTypeId,
  scheduled_date: '2027-01-15T10:00:00+08:00',
  notes: 'Please check brake noise.'
});
if (bookingError) throw bookingError;
```

Use actual future dates and IDs from your project. All client operations require authentication. A publishable key is designed for clients; a **secret/service-role key must stay on a trusted server**. See [API examples](docs/API_EXAMPLES.md) and [RLS documentation](https://supabase.com/docs/guides/database/postgres/row-level-security).

## What is included

- Customer profiles, multiple vehicles, primary vehicle selection, manual mileage history.
- Bookings, staff approval/rescheduling/cancellation, and appointment status history.
- Atomic service entry with parts, line costs, SGD total, mileage and booklet updates.
- Time and mileage rules, duplicate-safe reminders, in-app notifications, parts condition estimates.
- Workshop metrics, overdue customer list, internal retention follow-ups, promotions and an append-only loyalty ledger.
- Approved knowledge articles, private customer conversations and messages. Only the trusted backend can insert assistant/system replies; assistant replies require a professional-inspection disclaimer.
- Database audit history in an unexposed `private` schema. App clients cannot read or edit it.

## Important project choices

This version serves **one workshop**. Staff/mechanics/admins see that workshop's customers. If you later serve unrelated workshops, add workshop membership and tenant policies before sharing the database with them.

Mileage is entered manually in kilometres. All event timestamps use `timestamptz`; show appointment times in `Asia/Singapore` in the UI. Money uses decimal values and service totals default to SGD. `service_record_parts.cost` is the **whole line cost**, while `total_cost` can also include labour; this is not a tax invoice or full billing system.

Rules use `mileage_km` (interval and warning threshold in km) or `time_months` (interval in calendar months, warning threshold in days). A part can have both. Unknown replacement dates/mileage remain unknown; they are never silently assumed. Estimates are advisory and use only tracked/manual data. See [design decisions and source mapping](docs/DESIGN.md).

Reminder generation is implemented but **not automatically scheduled**. Call `generate_maintenance_reminders` from a daily trusted server job and after mileage updates. It writes the in-app notification centre; email, SMS and push delivery require separate integrations. `sent_timestamp` means the in-app notification was created, not that an external message was delivered. The database stores AI conversations and approved knowledge; it does not train or run an AI model.

## Keep it maintainable

Keep this folder in a private Git repository. Do not commit `.env`, backups or customer exports. Use versioned migrations for structural edits and review changes with teammates. If you install using `INSTALL.sql`, see [operations](docs/OPERATIONS.md) before adopting CLI migrations so the initial migrations are not run twice.

Take regular off-site backups and test restores. Free cloud hosting and OneDrive alone do not guarantee permanent availability. Supabase recommends regular exports for free projects; paid backup options depend on the plan. See [backup and recovery guide](docs/OPERATIONS.md) and [official backups documentation](https://supabase.com/docs/guides/platform/backups).

## Verify locally

With Node.js installed, open a terminal in this folder:

```powershell
npm ci --ignore-scripts
npm test
npm run build:install
```

After schema changes, `npm run build` regenerates the installer, runs the database tests and refreshes the data dictionary, validation report and start page.

Tests execute the real migrations and RLS in PGlite, a PostgreSQL engine. The small Auth adapter under `tests` imitates identity claims for policy testing; it is never deployed. Supabase Auth email delivery, platform membership, API behavior and the live project still need verification after hosting. No Docker is required for these SQL tests. For the full local Supabase stack, install the Supabase CLI and a supported container runtime, then use `supabase start` and `supabase db reset` **against local development only**.
