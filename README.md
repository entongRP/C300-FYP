# C300-FYP
Smart Vehicle Maintenance &amp; Service Management Platform - Mr Amran's group

The database project is in [vehicle-maintenance-database](vehicle-maintenance-database/README.md). It contains the Supabase/PostgreSQL schema, versioned migrations, access policies, workflow functions, tests, TypeScript types and setup documentation.

- [Database setup and usage](vehicle-maintenance-database/README.md)
- [Database diagram](vehicle-maintenance-database/docs/ERD.mmd)
- [Data dictionary](vehicle-maintenance-database/docs/DATA_DICTIONARY.md)
- [Live deployment details](vehicle-maintenance-database/docs/DEPLOYMENT.md)

The live database remains hosted on Supabase. Publishing these files here does not recreate or move the hosted database. Do not rerun `INSTALL.sql` on the existing live project.

For local development, copy `vehicle-maintenance-database/.env.example` to `.env` inside that folder and fill in the appropriate Supabase connection values. Local environment files, dependencies and database backups are excluded from Git.
