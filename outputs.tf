# outputs.tf — terraform-google-monitoring-alert-policy
#
# No self_link — confirmed absent from this resource's live schema (see
# variables.tf header). id first (primary output), then name, per house
# convention. Nothing secret-adjacent is produced by this resource, so no
# output is marked sensitive.

output "id" {
 description = <<-EOT
 The policy's Terraform-internal resource identifier, format
 `{{name}}` (i.e. `projects/{{project}}/alertPolicies/{{alert_policy_id}}`).
 Primary output — reference this from any consumer needing the Terraform
 reference to the policy.
 EOT
 value = google_monitoring_alert_policy.this.id
}

output "name" {
 description = <<-EOT
 The policy's fully-qualified resource name, format
 `projects/[PROJECT_ID]/alertPolicies/[ALERT_POLICY_ID]`. This resource
 does not export a distinct self_link attribute — Cloud Monitoring's API
 surface has no self_link form for AlertPolicy (see README Architecture
 Notes).
 EOT
 value = google_monitoring_alert_policy.this.name
}
