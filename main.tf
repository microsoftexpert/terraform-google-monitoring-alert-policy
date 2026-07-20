# main.tf — terraform-google-monitoring-alert-policy
#
# Keystone: google_monitoring_alert_policy.this. No child/relationship
# resources — standalone module. `conditions` is rendered as a `dynamic`
# block iterating var.conditions (a keyed map, never a bare list/count) so
# adding or removing one condition does not reindex/force-replace the
# others.
#
# NAMING GOTCHA (see variables.tf header): this resource's label argument is
# `user_labels`, NOT `labels`. var.labels is intentionally wired to
# `user_labels` below — this is correct, not a typo.

resource "google_monitoring_alert_policy" "this" {
 display_name = var.display_name
 combiner = var.combiner
 enabled = var.enabled

 notification_channels = var.notification_channels
 severity = var.severity
 deletion_policy = var.deletion_policy

 # user_labels, not labels — see variables.tf header comment.
 user_labels = var.labels

 dynamic "conditions" {
 for_each = var.conditions
 content {
 display_name = conditions.value.display_name

 dynamic "condition_threshold" {
 for_each = conditions.value.condition_threshold != null ? [conditions.value.condition_threshold]: []
 content {
 filter = try(condition_threshold.value.filter, null)
 comparison = condition_threshold.value.comparison
 threshold_value = try(condition_threshold.value.threshold_value, null)
 duration = condition_threshold.value.duration
 denominator_filter = try(condition_threshold.value.denominator_filter, null)
 evaluation_missing_data = try(condition_threshold.value.evaluation_missing_data, null)

 dynamic "aggregations" {
 for_each = try(condition_threshold.value.aggregations, [])
 content {
 alignment_period = try(aggregations.value.alignment_period, null)
 per_series_aligner = try(aggregations.value.per_series_aligner, null)
 cross_series_reducer = try(aggregations.value.cross_series_reducer, null)
 group_by_fields = try(aggregations.value.group_by_fields, [])
 }
 }

 dynamic "denominator_aggregations" {
 for_each = try(condition_threshold.value.denominator_aggregations, [])
 content {
 alignment_period = try(denominator_aggregations.value.alignment_period, null)
 per_series_aligner = try(denominator_aggregations.value.per_series_aligner, null)
 cross_series_reducer = try(denominator_aggregations.value.cross_series_reducer, null)
 group_by_fields = try(denominator_aggregations.value.group_by_fields, [])
 }
 }

 dynamic "trigger" {
 for_each = try(condition_threshold.value.trigger, null) != null ? [condition_threshold.value.trigger]: []
 content {
 count = try(trigger.value.count, null)
 percent = try(trigger.value.percent, null)
 }
 }

 dynamic "forecast_options" {
 for_each = try(condition_threshold.value.forecast_options, null) != null ? [condition_threshold.value.forecast_options]: []
 content {
 forecast_horizon = forecast_options.value.forecast_horizon
 }
 }
 }
 }

 dynamic "condition_absent" {
 for_each = conditions.value.condition_absent != null ? [conditions.value.condition_absent]: []
 content {
 filter = try(condition_absent.value.filter, null)
 duration = condition_absent.value.duration

 dynamic "aggregations" {
 for_each = try(condition_absent.value.aggregations, [])
 content {
 alignment_period = try(aggregations.value.alignment_period, null)
 per_series_aligner = try(aggregations.value.per_series_aligner, null)
 cross_series_reducer = try(aggregations.value.cross_series_reducer, null)
 group_by_fields = try(aggregations.value.group_by_fields, [])
 }
 }

 dynamic "trigger" {
 for_each = try(condition_absent.value.trigger, null) != null ? [condition_absent.value.trigger]: []
 content {
 count = try(trigger.value.count, null)
 percent = try(trigger.value.percent, null)
 }
 }
 }
 }

 dynamic "condition_matched_log" {
 for_each = conditions.value.condition_matched_log != null ? [conditions.value.condition_matched_log]: []
 content {
 filter = condition_matched_log.value.filter
 label_extractors = try(condition_matched_log.value.label_extractors, {})
 }
 }

 dynamic "condition_monitoring_query_language" {
 for_each = conditions.value.condition_monitoring_query_language != null ? [conditions.value.condition_monitoring_query_language]: []
 content {
 query = condition_monitoring_query_language.value.query
 duration = condition_monitoring_query_language.value.duration
 evaluation_missing_data = try(condition_monitoring_query_language.value.evaluation_missing_data, null)

 dynamic "trigger" {
 for_each = try(condition_monitoring_query_language.value.trigger, null) != null ? [condition_monitoring_query_language.value.trigger]: []
 content {
 count = try(trigger.value.count, null)
 percent = try(trigger.value.percent, null)
 }
 }
 }
 }

 dynamic "condition_prometheus_query_language" {
 for_each = conditions.value.condition_prometheus_query_language != null ? [conditions.value.condition_prometheus_query_language]: []
 content {
 query = condition_prometheus_query_language.value.query
 duration = try(condition_prometheus_query_language.value.duration, null)
 evaluation_interval = try(condition_prometheus_query_language.value.evaluation_interval, null)
 labels = try(condition_prometheus_query_language.value.labels, {})
 rule_group = try(condition_prometheus_query_language.value.rule_group, null)
 alert_rule = try(condition_prometheus_query_language.value.alert_rule, null)
 disable_metric_validation = try(condition_prometheus_query_language.value.disable_metric_validation, null)
 }
 }

 dynamic "condition_sql" {
 for_each = conditions.value.condition_sql != null ? [conditions.value.condition_sql]: []
 content {
 query = condition_sql.value.query

 dynamic "minutes" {
 for_each = try(condition_sql.value.minutes, null) != null ? [condition_sql.value.minutes]: []
 content {
 periodicity = minutes.value.periodicity
 }
 }

 dynamic "hourly" {
 for_each = try(condition_sql.value.hourly, null) != null ? [condition_sql.value.hourly]: []
 content {
 periodicity = hourly.value.periodicity
 minute_offset = try(hourly.value.minute_offset, null)
 }
 }

 dynamic "daily" {
 for_each = try(condition_sql.value.daily, null) != null ? [condition_sql.value.daily]: []
 content {
 periodicity = daily.value.periodicity

 dynamic "execution_time" {
 for_each = try(daily.value.execution_time, null) != null ? [daily.value.execution_time]: []
 content {
 hours = try(execution_time.value.hours, null)
 minutes = try(execution_time.value.minutes, null)
 seconds = try(execution_time.value.seconds, null)
 nanos = try(execution_time.value.nanos, null)
 }
 }
 }
 }

 dynamic "row_count_test" {
 for_each = try(condition_sql.value.row_count_test, null) != null ? [condition_sql.value.row_count_test]: []
 content {
 comparison = row_count_test.value.comparison
 threshold = row_count_test.value.threshold
 }
 }

 dynamic "boolean_test" {
 for_each = try(condition_sql.value.boolean_test, null) != null ? [condition_sql.value.boolean_test]: []
 content {
 column = boolean_test.value.column
 }
 }
 }
 }
 }
 }

 dynamic "alert_strategy" {
 for_each = var.alert_strategy != null ? [var.alert_strategy]: []
 content {
 auto_close = try(alert_strategy.value.auto_close, null)
 notification_prompts = try(alert_strategy.value.notification_prompts, null)

 dynamic "notification_rate_limit" {
 for_each = try(alert_strategy.value.notification_rate_limit, null) != null ? [alert_strategy.value.notification_rate_limit]: []
 content {
 period = try(notification_rate_limit.value.period, null)
 }
 }

 dynamic "notification_channel_strategy" {
 for_each = try(alert_strategy.value.notification_channel_strategy, null) != null ? [alert_strategy.value.notification_channel_strategy]: []
 content {
 notification_channel_names = try(notification_channel_strategy.value.notification_channel_names, [])
 renotify_interval = try(notification_channel_strategy.value.renotify_interval, null)
 }
 }
 }
 }

 dynamic "documentation" {
 for_each = var.documentation != null ? [var.documentation]: []
 content {
 content = try(documentation.value.content, null)
 mime_type = try(documentation.value.mime_type, null)
 subject = try(documentation.value.subject, null)

 dynamic "links" {
 for_each = try(documentation.value.links, [])
 content {
 display_name = try(links.value.display_name, null)
 url = try(links.value.url, null)
 }
 }
 }
 }

 dynamic "timeouts" {
 for_each = var.timeouts != null ? [var.timeouts]: []
 content {
 create = try(timeouts.value.create, null)
 update = try(timeouts.value.update, null)
 delete = try(timeouts.value.delete, null)
 }
 }
}
