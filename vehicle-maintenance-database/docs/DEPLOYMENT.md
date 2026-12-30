# Your live database

The database is deployed in a separate Supabase project, **Smart Vehicle Maintenance FYP**, under **quinns25's Org**, in Singapore (`ap-southeast-1`). The earlier project named `fyp` was inspected without schema changes and returned to its original paused state.

- [Open the live Table Editor](https://supabase.com/dashboard/project/fjajtlrkzhkonfjsziny/editor) to view and edit rows.
- [Open the project dashboard](https://supabase.com/dashboard/project/fjajtlrkzhkonfjsziny) for project settings.
- [Manage organization members](https://supabase.com/dashboard/org/gjroyzijcazzajypzcbe/team) to invite teammates with their own accounts. No invitations were sent by this task.
- API URL: `https://fjajtlrkzhkonfjsziny.supabase.co`.

Your local `.env` contains the project URL and a publishable client key. It is excluded from Git and the shareable ZIP. Generated TypeScript types are in `types/database.types.ts`. No secret/service-role key or database password was retrieved or stored.

## Installed and verified

- 19 public application tables and a private audit table, with RLS enabled.
- Four RLS-preserving summary/condition views and seven public workflow functions using private, authorization-checked implementations.
- Four recorded migrations; the local migration filenames match the live version history.
- Seven parts, four service types and four illustrative maintenance rules. No real customer data was imported.
- Live transaction checks exercised real Supabase Auth profile creation, ignored metadata role escalation, customer-to-customer isolation, blocked customer role edits, blocked decreasing mileage, booking creation and staff approval, atomic service completion, private AI messages and anonymous access denial.
- Temporary verification users, vehicles, bookings and service records were rolled back. The project has no app accounts yet. Initial catalog edits are recorded in the private audit log.
- After the recommended indexes were added, Supabase reported no warnings or critical issues across its security, performance and health checks. Informational notices remain for new/unused indexes and the intentionally inaccessible private audit table; these do not indicate public access.

The live checks are preserved in `sql/cloud-smoke-test.sql`. They are SQL-level checks against hosted Supabase. They do not test a completed mobile app, email delivery or a user's full browser sign-in journey.

Direct HTTP checks also passed: the Auth settings endpoint returned HTTP 200, while anonymous vehicle reads and workshop-metrics calls returned HTTP 401. Results are recorded in `docs/LIVE_API_CHECKS.json`; no keys or response bodies are included.

Deployment used the connected Supabase migration service. The local CLI executable was blocked by this Windows environment, so the recorded cloud migration versions were copied into the matching local SQL filenames. No database reset or untracked schema replacement was used.

## Start using it

1. Edit catalog descriptions and workshop-approved service intervals in Table Editor.
2. Build the mobile/web sign-in screens against this project, or create the first user in Authentication → Users. All new users start as customers.
3. To make the first workshop admin, replace the placeholder email in `sql/bootstrap-admin.sql` and run it in SQL Editor as project owner. App role assignment is separate from organization membership.
4. Use the RPC examples in `docs/API_EXAMPLES.md` for bookings and servicing. Direct database owner edits can bypass app restrictions and do not invoke every workflow side effect.
5. Configure your trusted daily reminder job and agree a backup schedule before real use. Reminder generation exists, but no automatic job, external message provider or AI model was configured.

**Do not run `INSTALL.sql` on this project again.** It is for new empty projects. Make future structural changes through new migrations after testing.
