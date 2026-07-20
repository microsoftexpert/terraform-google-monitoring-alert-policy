# variables.tf — terraform-google-monitoring-alert-policy
#
# Target resource: google_monitoring_alert_policy (keystone, "this"). Schema
# verified against the live hashicorp/google provider (v7.39.0,
# provider_doc_id 12683934).
#
# THREE HOUSE-DEVIATION NOTES — read before editing this file or main.tf:
#
# 1. NAMING GOTCHA — `labels` vs `user_labels`. This resource's actual
# provider argument for labels is `user_labels`, NOT `labels`. This module
# still exposes a `labels` variable (below) for consistency with every
# other module in the GCP library (the house universal-tail
# convention), but main.tf maps it onto `user_labels = var.labels` on the
# resource. Do not "fix" main.tf to `labels = var.labels` — the resource
# has no such argument and that would be a plan-time type error.
#
# 2. KNOWN CATALOG GAP — `notification_channels`. Each entry must already
# exist as a `google_monitoring_notification_channel` (format
# `projects/[PROJECT_ID]/notificationChannels/[CHANNEL_ID]`).
# `google_monitoring_notification_channel` is NOT yet a module in the # catalog, so this module cannot create or reference one via a Terraform
# resource reference — it accepts plain caller-supplied ID strings,
# created out-of-band (console, gcloud, or a future dedicated module).
#
# 3. NO self_link — confirmed absent from this resource's schema (Attributes
# Reference exports only `id` ({{name}}), `name`
# (projects/[PROJECT_ID]/alertPolicies/[ALERT_POLICY_ID]), and
# creation_record). outputs.tf does not invent one.
#
# PLAN-ONLY LIMITATION (documented, not fixed here) — each `conditions` map
# entry accepts up to six mutually-exclusive condition-type nested objects
# (condition_threshold, condition_absent, condition_matched_log,
# condition_monitoring_query_language, condition_prometheus_query_language,
# condition_sql). The live provider schema does not enforce "exactly one" as
# a local schema constraint (ExactlyOneOf/ConflictsWith) — a caller supplying
# two populated condition-type objects on the same entry passes
# `terraform validate`/`plan` cleanly and is rejected only by the Monitoring
# API at `apply` time. This module deliberately does not add its own
# cross-field `validation {}` block to paper over that gap (doing so would
# silently diverge this module's plan-time behavior from the real API
# contract callers hit outside this library) — see README Architecture
# Notes / Troubleshooting for the documented limitation.

variable "display_name" {
 description = <<-EOT
 A short name or phrase identifying the policy in dashboards,
 notifications, and incidents. Avoid reusing the same display name for
 multiple policies in the same project (the provider allows it, but it
 causes confusion in the Cloud Console). Limited to 512 Unicode
 characters (enforced below).
 EOT
 type = string

 validation {
 condition = length(var.display_name) > 0 && length(var.display_name) <= 512
 error_message = "display_name must be 1-512 Unicode characters."
 }
}

variable "combiner" {
 description = <<-EOT
 How to combine the results of this policy's `conditions` to determine
 whether an incident should be opened. Closed 3-value set:

 - "AND" — all conditions must be true.
 - "OR" — any condition being true opens an incident.
 - "AND_WITH_MATCHING_RESOURCE" — like AND, but only across conditions that
 are triggered by the same resource.
 EOT
 type = string

 validation {
 condition = contains(["AND", "OR", "AND_WITH_MATCHING_RESOURCE"], var.combiner)
 error_message = "combiner must be one of: AND, OR, AND_WITH_MATCHING_RESOURCE."
 }
}

variable "conditions" {
 description = <<-EOT
 Map of condition name => condition configuration. Each entry becomes one
 `conditions` block on the policy, keyed by a caller-assigned stable name
 (never a bare list — removing one condition from the middle of a map
 does not reindex/force-replace the others, unlike a list). A policy must
 declare between 1 and 6 entries (enforced below, per the GCP API limit).

 Each entry requires `display_name` plus exactly one of six
 mutually-exclusive condition-type objects — `condition_threshold` is
 modeled with the full nested shape (aggregations, trigger,
 denominator_filter/denominator_aggregations, evaluation_missing_data,
 forecast_options); the other five are modeled fully field-for-field but
 are lighter-weight resources with shallower nesting. See the
 PLAN-ONLY LIMITATION note at the top of this file: supplying more than
 one condition-type object on the same entry is not caught by this
 module's `validation {}` blocks — it is a genuine API-level rejection.

 {
 "high-cpu" = {
 display_name = "High CPU utilization"
 condition_threshold = {
 filter = "metric.type=\"compute.googleapis.com/instance/cpu/utilization\" AND resource.type=\"gce_instance\""
 comparison = "COMPARISON_GT"
 threshold_value = 0.8
 duration = "300s"
 aggregations = [
 { alignment_period = "60s", per_series_aligner = "ALIGN_MEAN" }
 ]
 }
 }
 }
 EOT

 type = map(object({
 display_name = string

 condition_threshold = optional(object({
 filter = optional(string)
 duration = string
 comparison = string
 threshold_value = optional(number)
 trigger = optional(object({
 count = optional(number)
 percent = optional(number)
 }))
 aggregations = optional(list(object({
 alignment_period = optional(string)
 per_series_aligner = optional(string)
 cross_series_reducer = optional(string)
 group_by_fields = optional(list(string), [])
 })), [])
 denominator_filter = optional(string)
 denominator_aggregations = optional(list(object({
 alignment_period = optional(string)
 per_series_aligner = optional(string)
 cross_series_reducer = optional(string)
 group_by_fields = optional(list(string), [])
 })), [])
 evaluation_missing_data = optional(string)
 forecast_options = optional(object({
 forecast_horizon = string
 }))
 }))

 condition_absent = optional(object({
 filter = optional(string)
 duration = string
 aggregations = optional(list(object({
 alignment_period = optional(string)
 per_series_aligner = optional(string)
 cross_series_reducer = optional(string)
 group_by_fields = optional(list(string), [])
 })), [])
 trigger = optional(object({
 count = optional(number)
 percent = optional(number)
 }))
 }))

 condition_matched_log = optional(object({
 filter = string
 label_extractors = optional(map(string), {})
 }))

 condition_monitoring_query_language = optional(object({
 query = string
 duration = string
 trigger = optional(object({
 count = optional(number)
 percent = optional(number)
 }))
 evaluation_missing_data = optional(string)
 }))

 condition_prometheus_query_language = optional(object({
 query = string
 duration = optional(string)
 evaluation_interval = optional(string)
 labels = optional(map(string), {})
 rule_group = optional(string)
 alert_rule = optional(string)
 disable_metric_validation = optional(bool, false)
 }))

 condition_sql = optional(object({
 query = string
 minutes = optional(object({
 periodicity = number
 }))
 hourly = optional(object({
 periodicity = number
 minute_offset = optional(number)
 }))
 daily = optional(object({
 periodicity = number
 execution_time = optional(object({
 hours = optional(number)
 minutes = optional(number)
 seconds = optional(number)
 nanos = optional(number)
 }))
 }))
 row_count_test = optional(object({
 comparison = string
 threshold = string
 }))
 boolean_test = optional(object({
 column = string
 }))
 }))
 }))

 validation {
 condition = length(var.conditions) >= 1 && length(var.conditions) <= 6
 error_message = "conditions: a policy must declare between 1 and 6 conditions (GCP API limit)."
 }

 validation {
 condition = alltrue([
 for k, v in var.conditions: v.condition_threshold == null ? true: contains(["COMPARISON_GT", "COMPARISON_GE", "COMPARISON_LT", "COMPARISON_LE", "COMPARISON_EQ", "COMPARISON_NE"],
 v.condition_threshold.comparison)
 ])
 error_message = "conditions[*].condition_threshold.comparison must be one of: COMPARISON_GT, COMPARISON_GE, COMPARISON_LT, COMPARISON_LE, COMPARISON_EQ, COMPARISON_NE. Note: the Monitoring API itself currently accepts only COMPARISON_GT/COMPARISON_LT for metric-threshold conditions — the other four are retained in the schema for backward-compatible state import but are rejected by the API at apply time (see README Architecture Notes)."
 }

 validation {
 condition = alltrue([
 for k, v in var.conditions:
 v.condition_threshold == null || v.condition_threshold.evaluation_missing_data == null ? true: contains(["EVALUATION_MISSING_DATA_INACTIVE", "EVALUATION_MISSING_DATA_ACTIVE", "EVALUATION_MISSING_DATA_NO_OP"],
 v.condition_threshold.evaluation_missing_data)
 ])
 error_message = "conditions[*].condition_threshold.evaluation_missing_data must be one of: EVALUATION_MISSING_DATA_INACTIVE, EVALUATION_MISSING_DATA_ACTIVE, EVALUATION_MISSING_DATA_NO_OP."
 }

 validation {
 condition = alltrue(flatten([
 for k, v in var.conditions: v.condition_threshold == null ? [true]: [
 for agg in v.condition_threshold.aggregations:
 agg.per_series_aligner == null ? true: contains([
 "ALIGN_NONE", "ALIGN_DELTA", "ALIGN_RATE", "ALIGN_INTERPOLATE", "ALIGN_NEXT_OLDER",
 "ALIGN_MIN", "ALIGN_MAX", "ALIGN_MEAN", "ALIGN_COUNT", "ALIGN_SUM", "ALIGN_STDDEV",
 "ALIGN_COUNT_TRUE", "ALIGN_COUNT_FALSE", "ALIGN_FRACTION_TRUE", "ALIGN_PERCENTILE_99",
 "ALIGN_PERCENTILE_95", "ALIGN_PERCENTILE_50", "ALIGN_PERCENTILE_05", "ALIGN_PERCENT_CHANGE"
 ], agg.per_series_aligner)
 ]
 ]))
 error_message = "conditions[*].condition_threshold.aggregations[*].per_series_aligner must be a valid ALIGN_* value (see README Provider/Versions for the full list)."
 }

 validation {
 condition = alltrue(flatten([
 for k, v in var.conditions: v.condition_threshold == null ? [true]: [
 for agg in v.condition_threshold.aggregations:
 agg.cross_series_reducer == null ? true: contains([
 "REDUCE_NONE", "REDUCE_MEAN", "REDUCE_MIN", "REDUCE_MAX", "REDUCE_SUM", "REDUCE_STDDEV",
 "REDUCE_COUNT", "REDUCE_COUNT_TRUE", "REDUCE_COUNT_FALSE", "REDUCE_FRACTION_TRUE",
 "REDUCE_PERCENTILE_99", "REDUCE_PERCENTILE_95", "REDUCE_PERCENTILE_50", "REDUCE_PERCENTILE_05"
 ], agg.cross_series_reducer)
 ]
 ]))
 error_message = "conditions[*].condition_threshold.aggregations[*].cross_series_reducer must be a valid REDUCE_* value (see README Provider/Versions for the full list)."
 }

 validation {
 condition = alltrue(flatten([
 for k, v in var.conditions: v.condition_threshold == null ? [true]: [
 for agg in v.condition_threshold.denominator_aggregations:
 agg.per_series_aligner == null ? true: contains([
 "ALIGN_NONE", "ALIGN_DELTA", "ALIGN_RATE", "ALIGN_INTERPOLATE", "ALIGN_NEXT_OLDER",
 "ALIGN_MIN", "ALIGN_MAX", "ALIGN_MEAN", "ALIGN_COUNT", "ALIGN_SUM", "ALIGN_STDDEV",
 "ALIGN_COUNT_TRUE", "ALIGN_COUNT_FALSE", "ALIGN_FRACTION_TRUE", "ALIGN_PERCENTILE_99",
 "ALIGN_PERCENTILE_95", "ALIGN_PERCENTILE_50", "ALIGN_PERCENTILE_05", "ALIGN_PERCENT_CHANGE"
 ], agg.per_series_aligner)
 ]
 ]))
 error_message = "conditions[*].condition_threshold.denominator_aggregations[*].per_series_aligner must be a valid ALIGN_* value."
 }

 validation {
 condition = alltrue(flatten([
 for k, v in var.conditions: v.condition_threshold == null ? [true]: [
 for agg in v.condition_threshold.denominator_aggregations:
 agg.cross_series_reducer == null ? true: contains([
 "REDUCE_NONE", "REDUCE_MEAN", "REDUCE_MIN", "REDUCE_MAX", "REDUCE_SUM", "REDUCE_STDDEV",
 "REDUCE_COUNT", "REDUCE_COUNT_TRUE", "REDUCE_COUNT_FALSE", "REDUCE_FRACTION_TRUE",
 "REDUCE_PERCENTILE_99", "REDUCE_PERCENTILE_95", "REDUCE_PERCENTILE_50", "REDUCE_PERCENTILE_05"
 ], agg.cross_series_reducer)
 ]
 ]))
 error_message = "conditions[*].condition_threshold.denominator_aggregations[*].cross_series_reducer must be a valid REDUCE_* value."
 }

 validation {
 condition = alltrue(flatten([
 for k, v in var.conditions: v.condition_absent == null ? [true]: [
 for agg in v.condition_absent.aggregations:
 agg.per_series_aligner == null ? true: contains([
 "ALIGN_NONE", "ALIGN_DELTA", "ALIGN_RATE", "ALIGN_INTERPOLATE", "ALIGN_NEXT_OLDER",
 "ALIGN_MIN", "ALIGN_MAX", "ALIGN_MEAN", "ALIGN_COUNT", "ALIGN_SUM", "ALIGN_STDDEV",
 "ALIGN_COUNT_TRUE", "ALIGN_COUNT_FALSE", "ALIGN_FRACTION_TRUE", "ALIGN_PERCENTILE_99",
 "ALIGN_PERCENTILE_95", "ALIGN_PERCENTILE_50", "ALIGN_PERCENTILE_05", "ALIGN_PERCENT_CHANGE"
 ], agg.per_series_aligner)
 ]
 ]))
 error_message = "conditions[*].condition_absent.aggregations[*].per_series_aligner must be a valid ALIGN_* value."
 }

 validation {
 condition = alltrue(flatten([
 for k, v in var.conditions: v.condition_absent == null ? [true]: [
 for agg in v.condition_absent.aggregations:
 agg.cross_series_reducer == null ? true: contains([
 "REDUCE_NONE", "REDUCE_MEAN", "REDUCE_MIN", "REDUCE_MAX", "REDUCE_SUM", "REDUCE_STDDEV",
 "REDUCE_COUNT", "REDUCE_COUNT_TRUE", "REDUCE_COUNT_FALSE", "REDUCE_FRACTION_TRUE",
 "REDUCE_PERCENTILE_99", "REDUCE_PERCENTILE_95", "REDUCE_PERCENTILE_50", "REDUCE_PERCENTILE_05"
 ], agg.cross_series_reducer)
 ]
 ]))
 error_message = "conditions[*].condition_absent.aggregations[*].cross_series_reducer must be a valid REDUCE_* value."
 }

 validation {
 condition = alltrue([
 for k, v in var.conditions:
 v.condition_monitoring_query_language == null || v.condition_monitoring_query_language.evaluation_missing_data == null ? true: contains(["EVALUATION_MISSING_DATA_INACTIVE", "EVALUATION_MISSING_DATA_ACTIVE", "EVALUATION_MISSING_DATA_NO_OP"],
 v.condition_monitoring_query_language.evaluation_missing_data)
 ])
 error_message = "conditions[*].condition_monitoring_query_language.evaluation_missing_data must be one of: EVALUATION_MISSING_DATA_INACTIVE, EVALUATION_MISSING_DATA_ACTIVE, EVALUATION_MISSING_DATA_NO_OP."
 }

 validation {
 condition = alltrue([
 for k, v in var.conditions:
 v.condition_sql == null || v.condition_sql.row_count_test == null ? true: contains(["COMPARISON_GT", "COMPARISON_GE", "COMPARISON_LT", "COMPARISON_LE", "COMPARISON_EQ", "COMPARISON_NE"],
 v.condition_sql.row_count_test.comparison)
 ])
 error_message = "conditions[*].condition_sql.row_count_test.comparison must be one of: COMPARISON_GT, COMPARISON_GE, COMPARISON_LT, COMPARISON_LE, COMPARISON_EQ, COMPARISON_NE. Note: the Monitoring API currently accepts only COMPARISON_GT/COMPARISON_LT for SQL row-count thresholds."
 }
}

variable "enabled" {
 description = <<-EOT
 Whether the policy is enabled. Provider default is true. Left defaulted
 to true here — an alerting/observability control that silently defaults
 to disabled would be the opposite of secure-by-default (extension to
 this suite's secure-by-default table; see README Design Principles).
 EOT
 type = bool
 default = true
}

variable "notification_channels" {
 description = <<-EOT
 Notification channel ids to notify when incidents open/close, format
 `projects/[PROJECT_ID]/notificationChannels/[CHANNEL_ID]`.

 KNOWN CATALOG GAP: `google_monitoring_notification_channel` is not yet a
 module in this catalog, so these ids must be created out-of-band
 (Cloud Console, gcloud, or a future dedicated module) and supplied here
 as plain strings — this module accepts no Terraform resource reference
 for them.

 ["projects/casey-prod-observability/notificationChannels/1234567890123456789"]
 EOT
 type = list(string)
 default = []

 validation {
 condition = alltrue([
 for c in var.notification_channels: can(regex("^projects/[^/]+/notificationChannels/[^/]+$", c))
 ])
 error_message = "notification_channels: each entry must match projects/[PROJECT_ID]/notificationChannels/[CHANNEL_ID]."
 }
}

variable "alert_strategy" {
 description = <<-EOT
 Optional control over how this policy's notification channels are
 notified.

 {
 auto_close = "1800s" # close open incidents after 30 min of no data
 notification_rate_limit = { period = "300s" }
 notification_prompts = ["OPENED", "CLOSED"]
 notification_channel_strategy = {
 notification_channel_names = ["projects/casey-prod-observability/notificationChannels/123"]
 renotify_interval = "3600s"
 }
 }
 EOT
 type = object({
 auto_close = optional(string)
 notification_rate_limit = optional(object({
 period = optional(string)
 }))
 notification_prompts = optional(list(string), [])
 notification_channel_strategy = optional(object({
 notification_channel_names = optional(list(string), [])
 renotify_interval = optional(string)
 }))
 })
 default = null

 validation {
 condition = var.alert_strategy == null ? true: alltrue([
 for p in var.alert_strategy.notification_prompts: contains(["NOTIFICATION_PROMPT_UNSPECIFIED", "OPENED", "CLOSED"], p)
 ])
 error_message = "alert_strategy.notification_prompts entries must each be one of: NOTIFICATION_PROMPT_UNSPECIFIED, OPENED, CLOSED."
 }
}

variable "severity" {
 description = <<-EOT
 The severity of incidents generated by this policy, displayed on the
 Incident detail page and in notifications. Closed 3-value set: CRITICAL,
 ERROR, WARNING. Omit (null) to leave severity unset.
 EOT
 type = string
 default = null

 validation {
 condition = var.severity == null ? true: contains(["CRITICAL", "ERROR", "WARNING"], var.severity)
 error_message = "severity must be one of: CRITICAL, ERROR, WARNING."
 }
}

variable "documentation" {
 description = <<-EOT
 Optional freeform incident documentation shown in notifications. Not
 security-relevant.

 {
 content = "Runbook: https://wiki.example.com/high-cpu"
 mime_type = "text/markdown" # only supported value, per live schema
 subject = "High CPU on {{resource.label.instance_id}}"
 links = [{ display_name = "Runbook", url = "https://wiki.example.com/high-cpu" }]
 }
 EOT
 type = object({
 content = optional(string)
 mime_type = optional(string, "text/markdown")
 subject = optional(string)
 links = optional(list(object({
 display_name = optional(string)
 url = optional(string)
 })), [])
 })
 default = null

 validation {
 condition = var.documentation == null ? true: (var.documentation.content == null || length(var.documentation.content) <= 8192)
 error_message = "documentation.content must not exceed 8192 Unicode characters."
 }

 validation {
 condition = var.documentation == null ? true: (var.documentation.mime_type == null || var.documentation.mime_type == "text/markdown")
 error_message = "documentation.mime_type: only \"text/markdown\" is presently supported by the live schema."
 }

 validation {
 condition = var.documentation == null ? true: length(var.documentation.links) <= 3
 error_message = "documentation.links: at most 3 entries may be supplied."
 }

 validation {
 condition = var.documentation == null ? true: alltrue([
 for l in var.documentation.links:
 (l.display_name == null || length(l.display_name) <= 63) && (l.url == null || length(l.url) <= 2083)
 ])
 error_message = "documentation.links[*].display_name must be <=63 characters; documentation.links[*].url must be <=2083 characters."
 }
}

variable "deletion_policy" {
 description = <<-EOT
 Whether Terraform is prevented from destroying the policy. Provider
 default is "DELETE". Closed 3-value set:

 - "DELETE" — a destroy/apply that would delete the resource proceeds (provider default).
 - "ABANDON" — Terraform drops the resource from state without calling the API.
 - "PREVENT" — a destroy/apply that would delete the resource fails.

 Note this is distinct from `deletion_protection` on resources that
 expose that argument — google_monitoring_alert_policy does not; this is
 the resource's own guard mechanism (see README Architecture Notes).
 EOT
 type = string
 default = "DELETE"

 validation {
 condition = contains(["DELETE", "ABANDON", "PREVENT"], var.deletion_policy)
 error_message = "deletion_policy must be one of: DELETE, ABANDON, PREVENT."
 }
}

variable "labels" {
 description = <<-EOT
 Labels applied to the alert policy. NAMING GOTCHA: mapped onto the
 resource's `user_labels` argument in main.tf — the underlying provider
 argument is `user_labels`, not `labels` (see the header comment in this
 file). Exposed as `labels` here purely for house-convention consistency
 with every other module in this library.

 Up to 64 entries; each key and value limited to 63 Unicode characters or
 128 bytes, whichever is smaller (enforced below at the 63-character
 bound — the byte bound is a further, tighter constraint the provider
 itself enforces at apply time for multi-byte values). Keys/values must
 be lowercase letters, numerals, underscores, or hyphens only; keys must
 begin with a letter.

 { environment = "prod", team = "platform" }
 EOT
 type = map(string)
 default = {}

 validation {
 condition = alltrue([
 for k, v in var.labels: can(regex("^[a-z][a-z0-9_-]{0,62}$", k)) && can(regex("^[a-z0-9_-]{0,63}$", v))
 ])
 error_message = "labels: keys must start with a lowercase letter and contain only lowercase letters, numbers, underscores, or hyphens (max 63 chars); values must match the same character set (max 63 chars)."
 }

 validation {
 condition = length(var.labels) <= 64
 error_message = "labels: no more than 64 entries may be assigned to a single alert policy."
 }
}

variable "timeouts" {
 description = <<-EOT
 Optional create/update/delete timeouts for the
 google_monitoring_alert_policy resource. Verified against the live
 schema: this resource supports all three (create/update/delete each
 default to 20 minutes in the provider).

 { create = "10m", update = "10m", delete = "10m" }
 EOT
 type = object({
 create = optional(string)
 update = optional(string)
 delete = optional(string)
 })
 default = null
}
