# Editing, sharing and recovery

## Team ownership

Use a Supabase organization the team can maintain after the FYP. Keep recovery access with the project owner and an agreed successor. Invite individual accounts to the organization; do not share one password. [Platform roles](https://supabase.com/docs/guides/platform/access-control) determine who can access the Dashboard and SQL Editor. App roles in `profiles` determine what customers and workshop users can do in your software.

Store this folder in a private Git repository, excluding secrets, exports and `node_modules`. This delivery does not publish a repository or invite teammates. OneDrive can keep copies of SQL and documentation, but should not hold the only recoverable backup of real customer data.

## Versioned changes

The delivered live project already has all four migrations recorded, and local filenames match those versions. Do not repair or reinstall its initial history. The manual-history instructions below apply only to a different project installed by pasting `INSTALL.sql`.

For a CLI-first setup on a new empty project, install the Supabase CLI and use:

```powershell
supabase login
supabase link --project-ref YOUR_PROJECT_REF
supabase db push
```

The migrations create the schema; `db push` does not load the reference seed by default. Run `supabase/seed.sql` through SQL Editor once, or use the CLI's supported seed option after reviewing what will be loaded.

If you installed a different project through `INSTALL.sql`, the schema exists but CLI migration history has not been recorded. **Do not push those migrations again.** After verifying that all four migrations match the installed schema, reconcile history using the official [`migration repair`](https://supabase.com/docs/reference/cli/supabase-migration-repair) workflow. Check the installed CLI's `--help` first, including whether it needs `--linked` to target a hosted project:

```powershell
supabase migration repair 20261224083058 --status applied
supabase migration repair 20261224083104 --status applied
supabase migration repair 20261224083109 --status applied
supabase migration repair 20261224083416 --status applied
supabase migration list
```

For later structural edits, create a new timestamped migration, run the complete tests, apply to a development project, and then apply the reviewed change to the shared project. Never edit already-applied migrations to hide a schema change. Update tests and regenerate `INSTALL.sql` for future fresh installs using `npm run build:install`. Direct Table Editor row changes are normal data edits; adding/dropping columns should be captured in migrations.

Avoid `supabase db reset` on the hosted/shared project. Local reset destroys local development data and recreates from migrations and seed; use it only when that loss is intended. See [official migrations guide](https://supabase.com/docs/guides/deployment/database-migrations).

## Backup routine

For active development, make a database export after significant work and before every schema change. For real use, agree a daily schedule and retention period appropriate to the workshop, and keep protected off-site copies. Periodically restore a backup into an isolated project and check it. Keep the migration source and backup date together.

The helper script creates a custom-format dump of the **application `public` and `private` schemas** using PostgreSQL `pg_dump`. Use a client version compatible with the server, and connection details from Dashboard **Connect**. Choose a direct or session-pooler connection suitable for your network; avoid the transaction pooler for dumps. The script asks for the password without putting it in command history.

```powershell
.\scripts\backup.ps1 -DatabaseHost YOUR_DATABASE_HOST -DatabaseUser YOUR_CONNECTION_USER -Port 5432
```

Treat the dump as sensitive because it includes customer records and private audit history. It is excluded from Git. Keep another protected copy in an agreed team backup location, and record the file's hash if you use one to check transfer integrity.

### Full recovery requires Auth too

The helper is an **application backup**, not a complete Supabase project backup. The profile IDs refer to `auth.users`, so restoring app data alone into an unrelated project with different users will fail or lose identity mapping. Before real use, follow Supabase's documented [full backup/restore](https://supabase.com/docs/guides/platform/migrating-within-supabase/backup-restore) process, including Auth users and roles, and test it in an isolated project. Auth is platform-managed; do not manually reconstruct user/password rows with ad hoc scripts. Storage files, Auth email settings, redirect URLs, server secrets and scheduled jobs need their own recovery steps.

For an **application-only restore test**, prepare a compatible Supabase development target with the same Auth IDs, inspect the dump with `pg_restore --list`, and restore to a clean compatible application schema. A custom dump contains schema objects as well as data; do not blindly restore it on top of an already-installed schema. Have the database owner review the restore plan. Never use `--clean` against production as an experiment.

Free plans need regular exports; hosted automatic backup/PITR availability depends on plan. Storage objects are not included in database backups. Confirm current options in [Supabase backups documentation](https://supabase.com/docs/guides/platform/backups), rather than assuming any tier guarantees permanent storage.

## Reminder job

Set up a daily scheduler on your trusted backend to call `generate_maintenance_reminders()` using a server-side service credential. Also invoke it after vehicle mileage is updated. The function is duplicate-safe. No external scheduler has been created by these files. Check job logs and test a known due reminder before relying on it. Do not put a service key into a browser, mobile app, checked-in SQL or URL.

## Verification after cloud installation

1. Sign up two test customers through real Supabase Auth and create one vehicle each. Confirm each user can see only their own records using the real app/API, not just the privileged SQL Editor.
2. Promote a separate test workshop account through trusted SQL. Book, approve, reschedule and complete a service, then confirm the customer's booklet, mileage, parts and notifications update.
3. Try invalid customer writes: changing roles, reading another user's vehicle, creating service records and forging AI replies. Each must be rejected or return no visible rows.
4. Check an approaching time rule and mileage rule. Run the reminder job twice and verify only one notification per cycle.
5. Verify recovery in an isolated project and document who owns the project, repository and backup location.

The included local tests verify PostgreSQL schema/workflow behavior and simulated identity claims. They do not establish that remote project settings, Auth emails, API routing or external jobs are configured correctly.
