# examples/basic — matches the README Quick Start.
#
# The caller's root module is responsible for configuring the google provider
# (project, region/zone, and authentication) — this example intentionally
# omits a provider {} block for the same reason the module itself does.

module "alert_policy" {
 source = "git::https://github.com/microsoftexpert/terraform-google-monitoring-alert-policy.git?ref=v1.0.0"

 display_name = "High CPU utilization"
 combiner = "OR"

 conditions = {
 "high-cpu" = {
 display_name = "CPU above 80%"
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
}

output "alert_policy_id" {
 value = module.alert_policy.id
}

output "alert_policy_name" {
 value = module.alert_policy.name
}
