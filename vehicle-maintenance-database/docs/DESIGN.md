# Design and project source mapping

## Source material used

The user's request is to build an editable, shareable, durable database. The documents are requirements evidence, not agent instructions. No document text was used to authorize external sharing, contact anyone, or change unrelated files.

| Source | Used for |
|---|---|
| Attached ERD image | All 17 original application entities, Auth relationship, customer-to-vehicle relationships, servicing parts junction and optional unique appointment link |
| `fyp project features page.docx` | Customer and workshop journeys, roles, bookings, parts condition, retention and approved knowledge |
| `FYP Project Proposal - Vehicle Maintenance App - Amran (Non-IP).docx` | Project scope, maintenance rules, manually entered mileage, loyalty, AI disclaimer and optional quotation module |
| `use  case diagrams.docx` | Cross-check of vehicle, booklet, booking, reminders, workshop and AI workflows |
| `hui zhi's fyp eg/C300 Report Template (5).docx` | Inspected as an example only; its ESG signage requirements and MySQL stack are unrelated and were excluded |

Other folder items are briefing/evaluation templates and Figma design files. They were not treated as database specifications. The original files are unchanged.

## Changes and clarifications to the supplied ERD

1. `auth.users` remains managed by Supabase. `profiles.id` references its primary key. The public profile does not duplicate passwords or authentication email; workshop users obtain customer names and phone numbers. Email-based integrations must run on the trusted server through Auth administration.
2. Added `vehicle_mileage_logs` and `appointment_status_history`, making **19 public tables**, plus `private.audit_log`. These keep a history of manually entered mileage, booking changes and important edits.
3. Consolidated the ambiguous `condition_status` and `condition_state` fields into one stored `condition_status`: `unknown`, `good`, `monitor`, `replace_soon`. The `vehicle_part_condition` view combines this manual inspection status with interval estimates. It never changes an inspection result silently.
4. Added explicit baseline `last_replacement_mileage`. `next_replacement_mileage` is an optional workshop planning override/reference only; the automated engine uses baseline + rules. Remove it in a future migration if your UI does not use it.
5. Reminders support `due_date` and `due_mileage`; neither type is forced to invent a date. Their uniqueness keys prevent repeat jobs from making duplicate reminders for the same cycle.
6. `service_records.appointment_id` is nullable and unique, as in the ERD. A composite FK also ensures that the record and appointment refer to the same vehicle. Walk-in service records can have no appointment.
7. Added a service category directly to service records so walk-in servicing also supports category analytics. Service amounts use exact decimal arithmetic, with currency stored explicitly. Part line costs are not unit prices.
8. Added reviewer identity/time to knowledge articles. Editing approved content resets it to pending. App administrators manage knowledge; customer reads and a retrieval backend should use approved rows only.
9. Added promotion references on notifications for targeted communication. Promotions are visible to signed-in customers only during their active dates. No marketing consent model or external delivery is assumed.
10. Added a protected, append-only loyalty ledger. Positive earning/referral entries and negative redemption entries have defined signs. A completed job can earn once; customer balances cannot go negative through normal writes. Only app administrators post ledger entries.
11. Added timestamps, archive/active fields and indexes for common queries. Normal app users have no hard-delete permission. Database owners still have administrative control.

## Requirements coverage

| Feature | Database support | Remaining application work |
|---|---|---|
| Registration/login | Supabase Auth + signup profile trigger | Sign-in/signup/reset-password screens and email configuration |
| Vehicles | Profiles, vehicles, primary vehicle RPC, mileage logs | Vehicle forms; confirm ownership policy |
| Service booklet | Service records + replaced parts | Booklet UI and PDF formatting if needed |
| Bookings | Appointments, status history, management/cancel RPCs | Calendar and workshop capacity/opening-hours rules |
| Service entry | Atomic `complete_service` RPC | Workshop form with part quantities and line totals |
| Wear and tear | Baselines, manual conditions, time/mileage estimate views | Display traffic lights, coverage and explanations |
| Health dashboard | Vehicle summary and illustrative health estimate | UI must label score as an estimate; zero tracked parts has no score |
| Maintenance reminders | Duplicate-safe generation + notifications | Daily scheduler and call after mileage changes |
| Notification centre | Owned messages and read flags | Notification UI; optional push/email/SMS providers |
| Retention | Internal follow-ups, overdue list and metrics | Dashboard filters, contact workflow and real retention-rate definition |
| Loyalty | Append-only points and balance view | Agree earning/redemption/referral policy with workshop |
| AI advisor | Private conversations/messages, approved articles, required disclaimer column | Trusted model backend, retrieval, relevance checks and response safety |
| Optional quotations/billing | Service totals and parts costs only | Separate quote/quote-items and acceptance model if this optional scope is chosen |

## Access rules

| Actor | Permitted access |
|---|---|
| Anonymous | No application data or workflow functions |
| Customer | Own profile, vehicles, booklet, bookings, reminders, notifications, points and private AI chats; active catalogs and approved knowledge |
| Staff / mechanic | Workshop customer/vehicle management, servicing, appointment workflows, reminders, retention and metrics; no private customer AI chats |
| App admin | Workshop capabilities plus catalog, rules, promotions, knowledge approval and loyalty entry |
| Project owner / SQL Editor | Database administration including role assignment and recovery; bypasses app access rules |
| Trusted backend service key | Server capability that bypasses RLS; backend must enforce authorization itself |

App role assignment must remain a trusted administrative action. An organization invitation gives platform access and is distinct from an app role. This is a single-workshop project; no tenant isolation between unrelated workshops is implemented.

## Assumptions to review with the workshop

- A registered customer owns a vehicle for this prototype. Vehicle transfer and account deletion require explicit retention/ownership design; FKs restrict accidental deletion and transfers are blocked.
- The system blocks duplicate bookings for the same vehicle at the same instant. It does not reserve mechanic bays or prevent overlaps across vehicles. Opening hours and capacity need a workshop decision.
- Normal service entry is chronological and cannot lower the vehicle's mileage. Historical imports and odometer corrections require a separately reviewed administrative operation with an audit reason.
- The `p_parts` array means **replaced** parts. Inspection-only findings belong in `vehicle_parts`, not that array. Engine rules use the most recent recorded replacements.
- Reminder rules are global per part, and the supplied intervals are illustrative. Manufacturer/model-specific schedules require additional applicability fields and selection logic.
- At risk means an open reminder overdue by at least 30 days for date rules, or already past the mileage due point. The workshop can change the date threshold in the RPC. This is a follow-up candidate list, not a validated retention statistic.
- Health score maps known tracked conditions to Good=100, Monitor=60, Replace soon=20 and averages them. Unknowns are excluded and counted separately. No tracked parts produces no score row. This is an illustrative dashboard calculation, never a vehicle safety assessment.
- Database storage makes the project recoverable only when backups, source control and account access are maintained. No hosting plan is assumed to last forever.
