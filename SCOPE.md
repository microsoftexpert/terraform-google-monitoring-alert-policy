# SCOPE.md — terraform-google-monitoring-alert-policy

## Design intent

This module provisions a single Cloud Monitoring alert policy (`google_monitoring_alert_policy`) —
one or more conditions combined via `combiner`, routed to caller-supplied notification channel ids.
It is a **terminal/leaf module** in the current Casey's authoring order: nothing in the catalog consumes
this module's own outputs, but it commonly references resource ids or metric identifiers from any
module ahead of it (compute, GKE, Cloud SQL, storage, and so on) inside its
`condition_threshold.filter` strings (an informational reference, not a structural Terraform
dependency).

## In scope

- `google_monitoring_alert_policy.this` (single keystone resource).
- `conditions` rendered as a `dynamic` block over `var.conditions` — a caller-keyed map, never a
  bare list/count, so removing one condition from the middle does not reindex/force-replace the
  others.

## Out of scope / consumed by id

- `google_monitoring_notification_channel` — **KNOWN CATALOG GAP**. This module accepts
  notification channel ids as plain caller-supplied strings
  (`projects/[PROJECT_ID]/notificationChannels/[CHANNEL_ID]`), created out-of-band (Cloud Console,
  gcloud, or a future dedicated `terraform-google-monitoring-notification-channel` module). It cannot
  create or reference a notification channel resource itself.
- Any upstream resource whose identifier appears inside a `condition_threshold.filter` (or other
  condition-type query/filter string) — e.g. a `google_sql_database_instance` id, a
  `google_compute_instance` name, a GKE cluster name. These are plain string interpolations into a
  monitoring filter expression, not Terraform resource references, and this module does not create
  or manage the referenced resource.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `notification_channels` | `list(string)` | None in current catalog — caller supplies ids created out of band (console, gcloud, or a future `terraform-google-monitoring-notification-channel` module); **KNOWN GAP** |
| _(informational)_ resource identifiers embedded in `conditions.*.filter` / `*.query` strings | string interpolation, not a structural reference | Any upstream compute/data/networking module (e.g. `terraform-google-compute-instance`, `terraform-google-gke-cluster`, `terraform-google-cloud-sql-instance`) |

## 🔑 Required IAM Roles

- `roles/monitoring.alertPolicyEditor` (preferred, least-privilege) — create, update, and delete
  alert policies.
- `roles/monitoring.admin` (broader) — required only if the applying principal also manages other
  Cloud Monitoring resources (dashboards, uptime checks, notification channels) in the same
  composition.

## ☁️ GCP Prerequisites

- `monitoring.googleapis.com` must already be enabled on the target project (via
  `terraform-google-project-services`, applied before this module).
- Any notification channel id supplied in `var.notification_channels` must already exist — this
  module does not validate channel existence at plan time (a plan-only library cannot make a live
  API call), and an invalid/non-existent id is rejected only at `apply` time.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Policy resource id, format `{{name}}` | None — terminal/leaf module |
| `name` | Fully-qualified policy name, format `projects/[PROJECT_ID]/alertPolicies/[ALERT_POLICY_ID]` | None — terminal/leaf module |

No `self_link` — confirmed absent from this resource's live schema (verified during initial authoring against
the live provider schema, provider_doc_id 12683934).

## Provider gotchas

1. Each `conditions` entry accepts exactly one of six mutually-exclusive condition-type nested
   objects (`condition_threshold`, `condition_absent`, `condition_matched_log`,
   `condition_monitoring_query_language`, `condition_prometheus_query_language`, `condition_sql`).
   The live schema does not enforce "exactly one" as a local constraint — supplying two populated
   condition-type objects on the same entry passes `terraform validate`/`plan` cleanly and is
   rejected only by the Monitoring API at `apply` time. This module deliberately does not add a
   cross-field `validation {}` block to catch this (see variables.tf header comment) — documented
   as a real, uncaught plan-only-posture limitation, not a bug to "fix" in code.
2. This resource's label argument is named `user_labels`, **not** `labels`. This module exposes
   `labels` to the caller for house-convention consistency with every other module in this library,
   but maps it internally (`user_labels = var.labels` in main.tf) — a caller reading the raw
   provider docs and expecting a `labels` argument on this resource specifically will not find one.
3. `notification_channels` is a **KNOWN CATALOG GAP** — this module accepts channel ids as
   caller-supplied strings, but `google_monitoring_notification_channel` is not yet a module in this
   library. Flagged as a candidate future catalog addition.
4. `comparison` (on `condition_threshold` and `condition_sql.row_count_test`) accepts a 6-value
   enum in the schema, but the Monitoring API itself currently only honors `COMPARISON_GT` and
   `COMPARISON_LT` for these condition types — the other four values are retained in the schema for
   backward-compatible state import and are rejected by the API at apply time if used on a new
   policy.
5. IAM propagation lag (up to ~60 seconds) applies to `roles/monitoring.alertPolicyEditor` grants
   made immediately before this module applies, per the house-wide note in this suite's conventions.

## Design decisions

- `enabled` defaults to `true` (the provider's own default) — an alerting/observability control
  that silently defaulted to disabled would be the opposite of secure-by-default. This suite ships no
  pre-existing row for alert policies, so this is documented as an extension to the house
  Secure-by-default table in this module's own README Design Principles section.
- `condition_threshold` is modeled with its full nested shape (aggregations, trigger,
  denominator_filter/denominator_aggregations, evaluation_missing_data, forecast_options) per
  this suite's "reach for max effort" convention on deeply-nested blocks. The other five condition-type
  variants are modeled fully field-for-field (never `any`) but are inherently shallower resources in
  the live schema, not a deliberately narrowed shape.
- No cross-field `validation {}` enforcing "exactly one condition-type object per entry" — see
  Provider gotcha 1. Adding one would silently diverge this module's plan-time behavior from the
  real API contract callers hit outside this library (a false sense of completeness), so it is
  documented as a limitation instead.
