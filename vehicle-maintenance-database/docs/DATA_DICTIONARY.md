# Data dictionary

Generated from the tested schema. UUID identifiers are generated automatically except profiles.id, which comes from Supabase Auth. All mileage is kilometres; timestamps have time zones.

## ai_conversations

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| id | uuid | NO | gen_random_uuid() |
| customer_id | uuid | NO | auth.uid() |
| title | text | NO | 'Maintenance question'::text |
| created_at | timestamp with time zone | NO | now() |

## ai_messages

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| id | uuid | NO | gen_random_uuid() |
| conversation_id | uuid | NO | — |
| sender_role | text | NO | — |
| content | text | NO | — |
| disclaimer | text | YES | — |
| created_at | timestamp with time zone | NO | now() |

## appointment_status_history

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| id | uuid | NO | gen_random_uuid() |
| appointment_id | uuid | NO | — |
| old_status | text | YES | — |
| new_status | text | NO | — |
| reason | text | YES | — |
| changed_by | uuid | YES | — |
| changed_at | timestamp with time zone | NO | now() |

## appointments

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| id | uuid | NO | gen_random_uuid() |
| vehicle_id | uuid | NO | — |
| service_type_id | uuid | NO | — |
| requested_by | uuid | NO | auth.uid() |
| scheduled_date | timestamp with time zone | NO | — |
| notes | text | NO | ''::text |
| status | text | NO | 'pending'::text |
| status_reason | text | YES | — |
| created_at | timestamp with time zone | NO | now() |
| updated_at | timestamp with time zone | NO | now() |

## knowledge_articles

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| id | uuid | NO | gen_random_uuid() |
| created_by | uuid | NO | auth.uid() |
| title | text | NO | — |
| content | text | NO | — |
| approval_status | text | NO | 'draft'::text |
| reviewed_by | uuid | YES | — |
| reviewed_at | timestamp with time zone | YES | — |
| source_reference | text | YES | — |
| created_at | timestamp with time zone | NO | now() |
| updated_at | timestamp with time zone | NO | now() |

## loyalty_balances

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| customer_id | uuid | YES | — |
| points_balance | bigint | YES | — |

## loyalty_transactions

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| id | uuid | NO | gen_random_uuid() |
| customer_id | uuid | NO | — |
| service_record_id | uuid | YES | — |
| points | integer | NO | — |
| transaction_type | text | NO | — |
| description | text | NO | ''::text |
| created_at | timestamp with time zone | NO | now() |

## maintenance_reminders

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| id | uuid | NO | gen_random_uuid() |
| vehicle_id | uuid | NO | — |
| rule_id | uuid | NO | — |
| due_date | date | YES | — |
| due_mileage | integer | YES | — |
| status | text | NO | 'pending'::text |
| sent_timestamp | timestamp with time zone | YES | — |
| created_at | timestamp with time zone | NO | now() |
| updated_at | timestamp with time zone | NO | now() |

## maintenance_rules

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| id | uuid | NO | gen_random_uuid() |
| part_id | uuid | NO | — |
| interval_type | text | NO | — |
| interval_value | integer | NO | — |
| reminder_threshold | integer | NO | 0 |
| is_active | boolean | NO | true |
| guidance | text | NO | ''::text |
| updated_at | timestamp with time zone | NO | now() |

## notifications

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| id | uuid | NO | gen_random_uuid() |
| customer_id | uuid | NO | — |
| reminder_id | uuid | YES | — |
| appointment_id | uuid | YES | — |
| promotion_id | uuid | YES | — |
| type | text | NO | — |
| message | text | NO | — |
| is_read | boolean | NO | false |
| read_at | timestamp with time zone | YES | — |
| created_at | timestamp with time zone | NO | now() |

## parts

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| id | uuid | NO | gen_random_uuid() |
| part_name | text | NO | — |
| description | text | NO | ''::text |
| is_active | boolean | NO | true |
| created_at | timestamp with time zone | NO | now() |
| updated_at | timestamp with time zone | NO | now() |

## profiles

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| id | uuid | NO | — |
| full_name | text | NO | ''::text |
| phone | text | YES | — |
| role | text | NO | 'customer'::text |
| created_at | timestamp with time zone | NO | now() |
| updated_at | timestamp with time zone | NO | now() |

## promotions

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| id | uuid | NO | gen_random_uuid() |
| title | text | NO | — |
| description | text | NO | ''::text |
| start_date | date | NO | — |
| end_date | date | NO | — |
| is_active | boolean | NO | true |
| created_at | timestamp with time zone | NO | now() |
| updated_at | timestamp with time zone | NO | now() |

## retention_followups

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| id | uuid | NO | gen_random_uuid() |
| vehicle_id | uuid | NO | — |
| assigned_to | uuid | YES | — |
| followup_type | text | NO | — |
| notes | text | NO | ''::text |
| status | text | NO | 'open'::text |
| followup_date | date | NO | — |
| created_at | timestamp with time zone | NO | now() |
| updated_at | timestamp with time zone | NO | now() |

## service_record_parts

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| id | uuid | NO | gen_random_uuid() |
| service_record_id | uuid | NO | — |
| part_id | uuid | NO | — |
| quantity | numeric | NO | — |
| cost | numeric | NO | — |

## service_records

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| id | uuid | NO | gen_random_uuid() |
| vehicle_id | uuid | NO | — |
| appointment_id | uuid | YES | — |
| serviced_by | uuid | NO | — |
| service_type_id | uuid | YES | — |
| service_date | date | NO | CURRENT_DATE |
| mileage | integer | NO | — |
| total_cost | numeric | NO | 0 |
| currency | character | NO | 'SGD'::bpchar |
| remarks | text | NO | ''::text |
| created_at | timestamp with time zone | NO | now() |
| updated_at | timestamp with time zone | NO | now() |

## service_types

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| id | uuid | NO | gen_random_uuid() |
| name | text | NO | — |
| description | text | NO | ''::text |
| duration_minutes | integer | NO | 60 |
| is_active | boolean | NO | true |
| updated_at | timestamp with time zone | NO | now() |

## vehicle_health_estimate

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| vehicle_id | uuid | YES | — |
| estimated_health_score | integer | YES | — |
| parts_with_known_condition | bigint | YES | — |
| parts_without_condition | bigint | YES | — |
| explanation | text | YES | — |

## vehicle_mileage_logs

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| id | uuid | NO | gen_random_uuid() |
| vehicle_id | uuid | NO | — |
| mileage | integer | NO | — |
| recorded_by | uuid | YES | — |
| source | text | NO | — |
| recorded_at | timestamp with time zone | NO | now() |

## vehicle_part_condition

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| vehicle_part_id | uuid | YES | — |
| vehicle_id | uuid | YES | — |
| part_id | uuid | YES | — |
| part_name | text | YES | — |
| inspected_condition | text | YES | — |
| estimated_condition | text | YES | — |
| condition_notes | text | YES | — |
| last_replaced_date | date | YES | — |
| last_replacement_mileage | integer | YES | — |
| inspected_at | timestamp with time zone | YES | — |
| explanation | text | YES | — |

## vehicle_parts

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| id | uuid | NO | gen_random_uuid() |
| vehicle_id | uuid | NO | — |
| part_id | uuid | NO | — |
| last_replaced_date | date | YES | — |
| last_replacement_mileage | integer | YES | — |
| next_replacement_mileage | integer | YES | — |
| condition_status | text | NO | 'unknown'::text |
| condition_notes | text | NO | ''::text |
| inspected_at | timestamp with time zone | YES | — |
| updated_at | timestamp with time zone | NO | now() |

## vehicle_service_summary

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| vehicle_id | uuid | YES | — |
| customer_id | uuid | YES | — |
| vehicle_number | text | YES | — |
| current_mileage | integer | YES | — |
| last_service_date | date | YES | — |
| next_appointment_at | timestamp with time zone | YES | — |
| next_reminder_date | date | YES | — |
| parts_replace_soon | bigint | YES | — |
| parts_unknown | bigint | YES | — |

## vehicles

| Column | PostgreSQL type | Nullable | Default |
|---|---|---|---|
| id | uuid | NO | gen_random_uuid() |
| customer_id | uuid | NO | — |
| vehicle_number | text | NO | — |
| brand | text | NO | — |
| model | text | NO | — |
| manufacture_year | smallint | NO | — |
| current_mileage | integer | NO | 0 |
| is_primary | boolean | NO | false |
| archived_at | timestamp with time zone | YES | — |
| created_at | timestamp with time zone | NO | now() |
| updated_at | timestamp with time zone | NO | now() |
