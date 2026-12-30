# Database validation

Run: 2026-12-24T08:36:49.415Z

Engine: PGlite PostgreSQL WASM with a test-only Supabase Auth adapter. All migrations and the assembled installer are executed on fresh databases.

63 / 63 checks passed.

| Result | Check |
|---|---|
| PASS | All migrations execute on PostgreSQL |
| PASS | Single-file installer succeeds on a fresh database |
| PASS | Reference seed is repeatable |
| PASS | Every public table has RLS enabled |
| PASS | API schema has no security-definer functions |
| PASS | Anonymous role has no default-grant access to application views |
| PASS | Signup creates customer profile and ignores metadata role |
| PASS | Customers see their own profile only |
| PASS | Customers cannot promote themselves |
| PASS | Customer can edit own contact details |
| PASS | Customer can register and edit their vehicle |
| PASS | Mileage cannot decrease |
| PASS | Mileage edits create history |
| PASS | Only one primary vehicle is allowed |
| PASS | Customers cannot create vehicles for other customers |
| PASS | Other customers cannot read or update a vehicle |
| PASS | Customers can book a future appointment |
| PASS | Past appointments are rejected |
| PASS | Customers cannot book another owner vehicle |
| PASS | Customers cannot approve bookings |
| PASS | Customers cannot insert service records |
| PASS | Customers cannot grant loyalty points |
| PASS | Customers can start a private AI conversation |
| PASS | Customers can add user messages |
| PASS | Customers cannot forge assistant messages |
| PASS | Other customers cannot read or write an AI conversation |
| PASS | Workshop staff can see customer vehicles |
| PASS | Workshop staff cannot read private AI chats |
| PASS | Staff cannot modify maintenance rules |
| PASS | Staff can approve a booking and produce history |
| PASS | Service completion rejects an underpriced parts total and rolls back |
| PASS | Service completion is atomic and updates mileage, parts and booking |
| PASS | A completed appointment cannot create a second job |
| PASS | Malformed parts abort the whole completion |
| PASS | Mileage threshold generates reminders once |
| PASS | Time thresholds generate separate due cycles once |
| PASS | Notification links must match their customer |
| PASS | Workshop dashboard metrics execute |
| PASS | Customers can read their completed service history |
| PASS | Customers cannot read internal retention notes |
| PASS | Customers can mark notifications read, without rewriting text |
| PASS | Customers cannot run workshop analytics or reminder generation |
| PASS | Summary views preserve customer row isolation |
| PASS | Admin can approve knowledge with reviewer attribution |
| PASS | Changing approved knowledge requires another review |
| PASS | Admin can award service points once |
| PASS | Redemptions cannot make the points balance negative |
| PASS | Loyalty ledger cannot be rewritten through the app |
| PASS | Other customers cannot see service, reminder, notification or reward data |
| PASS | Mechanic has workshop access |
| PASS | Workshop users cannot access private audit rows |
| PASS | Anonymous users have no table or workflow access |
| PASS | Trusted scheduler can run reminder generation |
| PASS | Foreign keys prevent mismatched vehicle / appointment linkage |
| PASS | Assistant messages require a disclaimer even for backend inserts |
| PASS | Append-only audit contains servicing and role changes |
| PASS | Nonfinite service amounts are rejected |
| PASS | Part condition view calculates time and mileage warnings |
| PASS | Condition views preserve ownership isolation |
| PASS | Primary vehicle switch is atomic |
| PASS | Customer can cancel an eligible own appointment |
| PASS | Customer cannot switch another owner primary or read risk list |
| PASS | Workshop risk list finds overdue vehicles |

Not verified here: hosted Supabase Auth/email, live REST API behavior, organization membership, scheduled jobs, concurrent multi-session workloads or off-site backup restoration. Those checks require your hosted project and deployment setup.
