# C300-FYP
Smart Vehicle Maintenance &amp; Service Management Platform - Mr Amran's group

The database project is in [vehicle-maintenance-database](vehicle-maintenance-database/README.md). It contains the Supabase/PostgreSQL schema, versioned migrations, access policies, workflow functions, tests, TypeScript types and setup documentation.

- [Database setup and usage](vehicle-maintenance-database/README.md)
- [Database diagram](vehicle-maintenance-database/docs/ERD.mmd)
- [Data dictionary](vehicle-maintenance-database/docs/DATA_DICTIONARY.md)
- [Live deployment details](vehicle-maintenance-database/docs/DEPLOYMENT.md)

The live database remains hosted on Supabase. Publishing these files here does not recreate or move the hosted database. Do not rerun `INSTALL.sql` on the existing live project.

For local development, copy `vehicle-maintenance-database/.env.example` to `.env` inside that folder and fill in the appropriate Supabase connection values. Local environment files, dependencies and database backups are excluded from Git.

## Run the connected web pages

From the C300-FYP folder in the VS Code terminal, run `python -m http.server 8000`.
Open [Customer](http://localhost:8000/customer/) or [Workshop](http://localhost:8000/workshop/).
Both use the hosted Smart Vehicle Maintenance FYP project through
`workshop/config.js`. Its publishable key is intended for browser use.
Never add a database password or service-role key to browser files.

Register a customer account on the customer page and confirm the email if
confirmation is enabled. Workshop sign-in requires an existing account with
a staff, mechanic or admin role in the database. Customer preview data remains
available at [Customer demo](http://localhost:8000/customer/?demo=1).
Customer reminders are read-only in the live app because the database restricts
reminder changes to workshop accounts.
