# ☁️ Google Cloud **Monitoring Alert Policy** Terraform Module

> Creates a single Cloud Monitoring alert policy (`google_monitoring_alert_policy`) — one or more
> conditions combined via `combiner`, routed to caller-supplied notification channel ids. Targets
> `hashicorp/google ~> 7.0`, Terraform `>= 1.12.0`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12.0-7B42BC?logo=terraform&logoColor=white)
![Google Provider](https://img.shields.io/badge/google-~%3E7.0-4285F4?logo=googlecloud&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Module Type](https://img.shields.io/badge/type-standalone-8957E5)
![Resources](https://img.shields.io/badge/resources-1-2E7D32)
![Posture](https://img.shields.io/badge/posture-plan--only-174EA6)

---

## 🧩 Overview

- 🔔 Creates one `google_monitoring_alert_policy` — the GCP resource behind the "Alerting Policy"
 product in Cloud Monitoring.
- 🧵 Renders `conditions` from a caller-keyed `map(object(...))` via a `dynamic` block — never a
 bare list/`count` — so removing one condition from the middle of a policy does not
 reindex/force-replace the others.
- 🎯 Models all six mutually-exclusive condition-type variants field-for-field:
 `condition_threshold` (fully typed, deepest nesting), `condition_absent`,
 `condition_matched_log`, `condition_monitoring_query_language`,
 `condition_prometheus_query_language`, `condition_sql`.
- 🔓 **KNOWN CATALOG GAP**: `notification_channels` accepts plain caller-supplied id strings —
 `google_monitoring_notification_channel` is not yet a module in this catalog, so this module
 cannot create or reference one via a Terraform resource reference.
- 🏷️ **Naming deviation**: exposes `labels` (house universal-tail convention) but wires it to the
 resource's actual `user_labels` argument in `main.tf` — this resource has no `labels` argument.
- 🧱 **Standalone, terminal/leaf module**: no `for_each` child collection of its own, and nothing
 in the current catalog consumes this module's outputs.

> 💡 **Why it matters:** alert policies are the last mile of an observability control — getting the
> condition shape, the combiner logic, and the notification wiring right (and knowing exactly where
> this library's plan-only `validate` stops being able to help you) is what turns a monitored metric
> into an actionable page.

---

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules actively maintained and continually improving. Thank you for being part of the community!

---

## 🗺️ Where this fits

```mermaid
graph LR
 PS["terraform-google-project-services"]:::external
 CI["terraform-google-compute-instance"]:::external
 GKE["terraform-google-gke-cluster"]:::external
 SQL["terraform-google-cloud-sql-instance"]:::external
 THIS["terraform-google-monitoring-alert-policy"]:::thisModule
 GAP["google_monitoring_notification_channel (no module yet)"]:::gap

 PS -. "enables monitoring.googleapis.com (informal prerequisite)".-> THIS
 CI -. "referenced in alert filter".-> THIS
 GKE -. "referenced in alert filter".-> THIS
 SQL -. "referenced in alert filter".-> THIS
 GAP -. "notification channel id (KNOWN GAP - no google_monitoring_notification_channel module yet)".-> THIS

 classDef thisModule fill:#4285F4,color:#ffffff,stroke:#174EA6,stroke-width:1px;
 classDef external fill:#E8EAED,color:#202124,stroke:#9AA0A6,stroke-width:1px,stroke-dasharray: 3 3;
 classDef gap fill:#E8EAED,color:#202124,stroke:#EA4335,stroke-width:1px,stroke-dasharray: 3 3;
```

This module has no natural "keystone sibling" the way a subnetwork module depends on a VPC network
— every inbound edge here is informational, not a structural Terraform dependency.
`terraform-google-project-services` (dashed) must have already enabled `monitoring.googleapis.com`.
`terraform-google-compute-instance`, `terraform-google-gke-cluster`, and `terraform-google-cloud-sql-instance` are
shown dashed because their resource identifiers commonly appear as plain string interpolations
inside a `condition_threshold.filter` (or other condition-type query/filter) — this is never a
Terraform `depends_on` or resource reference, just a human choosing which metric filter to write.
The dangling `google_monitoring_notification_channel` node is drawn explicitly, not omitted, because
this module's `notification_channels` input has no supplying module in the current catalog — see
Cross-Module Contract.

---

## 🧬 What this builds

```mermaid
graph LR
 subgraph Inputs
 A["var.display_name"]
 B["var.combiner"]
 C["var.conditions (map, 1..6 keyed entries)"]
 D["var.enabled"]
 E["var.notification_channels"]
 F["var.alert_strategy"]
 G["var.severity"]
 H["var.documentation"]
 I["var.deletion_policy"]
 J["var.labels"]
 K["var.timeouts"]
 end

 R["google_monitoring_alert_policy.this"]:::thisModule
 COND["conditions block - internal 1:many (dynamic, not a separate resource)"]:::internalChild

 A --> R
 B --> R
 D --> R
 E --> R
 F --> R
 G --> R
 H --> R
 I --> R
 J -- "user_labels = var.labels (naming gotcha)" --> R
 K --> R
 C -- "for_each" --> COND
 COND -- "rendered inside" --> R

 R --> O1["output: id"]
 R --> O2["output: name"]

 classDef thisModule fill:#4285F4,color:#ffffff,stroke:#174EA6,stroke-width:1px;
 classDef internalChild fill:#8957E5,color:#ffffff,stroke:#174EA6,stroke-width:1px,stroke-dasharray: 3 3;
```

**Resource inventory:**

| Resource | Cardinality | Notes |
|---|---|---|
| `google_monitoring_alert_policy.this` | Exactly 1 | Keystone; `conditions` is an internal `dynamic` collection, not a separate managed resource |

---

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| `hashicorp/google` provider | `~> 7.0` |
| Provider block | None — the caller configures `google` (project, region/zone, auth) |

**Schema notes that bite** (verified against `hashicorp/google` v7.39.0 via `terraform-registry`,
provider_doc_id `12683934`):

- **Mutually-exclusive condition-type blocks are not locally enforced.** Each `conditions` entry
 accepts exactly one of six condition-type objects, but the live schema has no
 `ExactlyOneOf`/`ConflictsWith` constraint between them — supplying two populated condition-type
 objects on the same entry passes `terraform validate`/`plan` cleanly and is rejected only by the
 Monitoring API at `apply` time.
- **`user_labels`, not `labels`.** This resource's label argument is `user_labels`. This module
 exposes `labels` to the caller for house-convention consistency, but maps it internally.
- **No `self_link`.** Attributes Reference exports only `id` (`{{name}}`) and `name`
 (`projects/[PROJECT_ID]/alertPolicies/[ALERT_POLICY_ID]`) — plus a read-only `creation_record`.
 Do not expect the URL form other GCP resources expose.
- **`comparison` accepts 6 values, the API honors 2.** `condition_threshold.comparison` and
 `condition_sql.row_count_test.comparison` both accept `COMPARISON_GT`, `COMPARISON_GE`,
 `COMPARISON_LT`, `COMPARISON_LE`, `COMPARISON_EQ`, `COMPARISON_NE` in the schema, but the
 Monitoring API currently only honors `COMPARISON_GT`/`COMPARISON_LT` for these condition types —
 the other four are retained for backward-compatible state import.
- **`notification_channels` has no live-existence check.** A malformed or non-existent channel id
 is a plan-time no-op and an apply-time rejection.
- **`timeouts` supports all three.** `create`/`update`/`delete` each default to 20 minutes — unlike
 some observability resources, nothing here is a partial-support N/A.

---

## 🔑 Required IAM Roles

- `roles/monitoring.alertPolicyEditor` (preferred, least-privilege) — create, update, and delete
 alert policies.
- `roles/monitoring.admin` (broader) — required only if the applying principal also manages other
 Cloud Monitoring resources in the same composition.

---

## ☁️ GCP Prerequisites

- `monitoring.googleapis.com` enabled on the target project (via `terraform-google-project-services`,
 applied before this module).
- Any notification channel id supplied in `notification_channels` must already exist — this module
 cannot validate channel existence at plan time.

---

## 📁 Module Structure

```
terraform-google-monitoring-alert-policy/
├── providers.tf # required_providers (hashicorp/google ~> 7.0) + required_version — no provider {} block
├── variables.tf # display_name, combiner, conditions, enabled, notification_channels, alert_strategy,
│ # severity, documentation, deletion_policy, labels (-> user_labels), timeouts
├── main.tf # google_monitoring_alert_policy.this
├── outputs.tf # id, name (no self_link)
├── README.md # this file
├── SCOPE.md # lightweight cross-module contract
└── examples/ # runnable example matching the Quick Start below
```

---

## ⚙️ Quick Start

```hcl
module "alert_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-monitoring-alert-policy.git?ref=v1.0.0"

  display_name = "High CPU utilization"
  combiner     = "OR"

  conditions = {
    "high-cpu" = {
      display_name = "CPU above 80%"
      condition_threshold = {
        filter          = "metric.type=\"compute.googleapis.com/instance/cpu/utilization\" AND resource.type=\"gce_instance\""
        comparison      = "COMPARISON_GT"
        threshold_value = 0.8
        duration        = "300s"
        aggregations = [
          { alignment_period = "60s", per_series_aligner = "ALIGN_MEAN" }
        ]
      }
    }
  }
}
```

The caller's root module configures the `google` provider (project, region/zone, and authentication
via ADC, Workload Identity Federation, or a service account key supplied out-of-band) — this module
accepts none of those as variables.

---

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Source module |
|---|---|---|
| `notification_channels` | `list(string)` | None in current catalog — caller supplies ids created out of band (console, gcloud, or a future `terraform-google-monitoring-notification-channel` module); **KNOWN GAP** |
| _(informational)_ resource identifiers embedded in `conditions.*.filter` / `*.query` | Plain string interpolation, not a structural Terraform reference | Any upstream compute/data/networking module (e.g. `terraform-google-compute-instance`, `terraform-google-gke-cluster`, `terraform-google-cloud-sql-instance`) |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Policy resource id, format `{{name}}` | None — terminal/leaf module |
| `name` | Fully-qualified policy name, `projects/[PROJECT_ID]/alertPolicies/[ALERT_POLICY_ID]` | None — terminal/leaf module |

---

## 📚 Example Library

<details><summary><strong>1 · Minimal condition_threshold policy</strong></summary>

```hcl
module "alert_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-monitoring-alert-policy.git?ref=v1.0.0"

  display_name = "High CPU utilization"
  combiner     = "OR"

  conditions = {
    "high-cpu" = {
      display_name = "CPU above 80%"
      condition_threshold = {
        filter          = "metric.type=\"compute.googleapis.com/instance/cpu/utilization\" AND resource.type=\"gce_instance\""
        comparison      = "COMPARISON_GT"
        threshold_value = 0.8
        duration        = "300s"
        aggregations = [
          { alignment_period = "60s", per_series_aligner = "ALIGN_MEAN" }
        ]
      }
    }
  }
}
```

> 💡 The single-condition, `OR`-combiner shape is the simplest valid policy: one metric-threshold
> condition, no notification channels yet (silent policy — see example 2 to wire notifications).
</details>

<details><summary><strong>2 · condition_threshold with notification channels</strong></summary>

```hcl
module "alert_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-monitoring-alert-policy.git?ref=v1.0.0"

  display_name = "High CPU utilization"
  combiner     = "OR"

  conditions = {
    "high-cpu" = {
      display_name = "CPU above 80%"
      condition_threshold = {
        filter          = "metric.type=\"compute.googleapis.com/instance/cpu/utilization\" AND resource.type=\"gce_instance\""
        comparison      = "COMPARISON_GT"
        threshold_value = 0.8
        duration        = "300s"
        aggregations = [
          { alignment_period = "60s", per_series_aligner = "ALIGN_MEAN" }
        ]
      }
    }
  }

  notification_channels = [
    "projects/casey-prod-observability/notificationChannels/1234567890123456789",
  ]
}
```

> ℹ️ **KNOWN CATALOG GAP**: `1234567890123456789` above is a placeholder id — no module in this
> catalog creates `google_monitoring_notification_channel` resources yet. Obtain real channel ids
> via Cloud Console, `gcloud beta monitoring channels list`, or a future dedicated module.
</details>

<details><summary><strong>3 · condition_absent — data-freshness check</strong></summary>

```hcl
module "alert_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-monitoring-alert-policy.git?ref=v1.0.0"

  display_name = "Heartbeat missing"
  combiner     = "OR"

  conditions = {
    "no-heartbeat" = {
      display_name = "No heartbeat metric for 10 minutes"
      condition_absent = {
        filter   = "metric.type=\"custom.googleapis.com/app/heartbeat\" AND resource.type=\"gce_instance\""
        duration = "600s"
        aggregations = [
          { alignment_period = "300s", per_series_aligner = "ALIGN_COUNT" }
        ]
      }
    }
  }
}
```

> 💡 `condition_absent` fires when a time series that was expected to keep reporting stops sending
> data points — useful for detecting a crashed or hung process that no longer emits its own
> heartbeat metric.
</details>

<details><summary><strong>4 · condition_matched_log — log-based alert</strong></summary>

```hcl
module "alert_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-monitoring-alert-policy.git?ref=v1.0.0"

  display_name = "Unhandled exception logged"
  combiner     = "OR"

  conditions = {
    "unhandled-exception" = {
      display_name = "Unhandled exception in application logs"
      condition_matched_log = {
        filter = "resource.type=\"gce_instance\" AND severity=ERROR AND textPayload:\"UnhandledException\""
        label_extractors = {
          instance_id = "EXTRACT(resource.labels.instance_id)"
        }
      }
    }
  }

  alert_strategy = {
    notification_rate_limit = { period = "300s" }
  }
}
```

> ⚠️ Per the live schema, "if set, no other conditions can be present" on `condition_matched_log` —
> this module cannot enforce that at plan time (see Architecture Notes); keep log-match policies to
> a single condition entry per policy. `alert_strategy.notification_rate_limit` is required by the
> API for log-match conditions in production use — shown here for completeness.
</details>

<details><summary><strong>5 · condition_monitoring_query_language (MQL)</strong></summary>

```hcl
module "alert_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-monitoring-alert-policy.git?ref=v1.0.0"

  display_name = "MQL-based disk write rate"
  combiner     = "OR"

  conditions = {
    "mql-disk-writes" = {
      display_name = "Disk write bytes rate too high (MQL)"
      condition_monitoring_query_language = {
        query    = <<-MQL
 fetch gce_instance
 | metric 'compute.googleapis.com/instance/disk/write_bytes_count'
 | align rate(1m)
 | every 1m
 | condition val > 1e8 '1'
 MQL
        duration = "300s"
      }
    }
  }
}
```

> ℹ️ MQL conditions express the full aggregation/comparison pipeline inside `query` itself — there
> is no separate `aggregations`/`comparison` argument on this condition type, unlike
> `condition_threshold`.
</details>

<details><summary><strong>6 · condition_prometheus_query_language (PromQL)</strong></summary>

```hcl
module "alert_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-monitoring-alert-policy.git?ref=v1.0.0"

  display_name = "PromQL CPU usage alert"
  combiner     = "OR"

  conditions = {
    "promql-cpu" = {
      display_name = "PromQL: compute CPU usage time > 0"
      condition_prometheus_query_language = {
        query               = "compute_googleapis_com:instance_cpu_usage_time > 0"
        duration            = "60s"
        evaluation_interval = "60s"
        alert_rule          = "AlwaysOn"
        rule_group          = "casey-default-rules"
      }
    }
  }

  alert_strategy = {
    auto_close = "1800s"
  }
}
```

> ℹ️ `evaluation_interval` must be a positive multiple of 30 seconds; `rule_group`/`alert_rule` are
> optional metadata used to trace this condition back to a source Prometheus alerting rule file.
</details>

<details><summary><strong>7 · condition_sql — scheduled Log Analytics query</strong></summary>

```hcl
module "alert_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-monitoring-alert-policy.git?ref=v1.0.0"

  display_name = "Elevated severity log volume"
  combiner     = "OR"

  conditions = {
    "sql-severity-rows" = {
      display_name = "Severity-flagged rows in the last 10 minutes"
      condition_sql = {
        query = "SELECT severity, resource FROM my_project.global._Default._AllLogs WHERE severity IS NOT NULL"
        minutes = {
          periodicity = 10
        }
        row_count_test = {
          comparison = "COMPARISON_GT"
          threshold  = "0"
        }
      }
    }
  }
}
```

> 🔒 SQL conditions examine a sliding window of logs using GoogleSQL and may incur additional
> Cloud Monitoring billing beyond the other five condition types — confirm cost expectations before
> enabling broadly.
</details>

<details><summary><strong>8 · Multiple conditions, combiner = AND</strong></summary>

```hcl
module "alert_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-monitoring-alert-policy.git?ref=v1.0.0"

  display_name = "CPU high AND memory high"
  combiner     = "AND"

  conditions = {
    "high-cpu" = {
      display_name = "CPU above 80%"
      condition_threshold = {
        filter          = "metric.type=\"compute.googleapis.com/instance/cpu/utilization\" AND resource.type=\"gce_instance\""
        comparison      = "COMPARISON_GT"
        threshold_value = 0.8
        duration        = "300s"
        aggregations    = [{ alignment_period = "60s", per_series_aligner = "ALIGN_MEAN" }]
      }
    }
    "high-memory" = {
      display_name = "Memory above 90%"
      condition_threshold = {
        filter          = "metric.type=\"agent.googleapis.com/memory/percent_used\" AND resource.type=\"gce_instance\""
        comparison      = "COMPARISON_GT"
        threshold_value = 90
        duration        = "300s"
        aggregations    = [{ alignment_period = "60s", per_series_aligner = "ALIGN_MEAN" }]
      }
    }
  }
}
```

> 💡 `combiner = "AND"` only opens an incident when every condition is simultaneously true — use
> this to reduce noise from single-metric blips.
</details>

<details><summary><strong>9 · Multiple conditions, combiner = OR</strong></summary>

```hcl
module "alert_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-monitoring-alert-policy.git?ref=v1.0.0"

  display_name = "Any instance-level failure"
  combiner     = "OR"

  conditions = {
    "high-cpu" = {
      display_name = "CPU above 80%"
      condition_threshold = {
        filter          = "metric.type=\"compute.googleapis.com/instance/cpu/utilization\" AND resource.type=\"gce_instance\""
        comparison      = "COMPARISON_GT"
        threshold_value = 0.8
        duration        = "300s"
        aggregations    = [{ alignment_period = "60s", per_series_aligner = "ALIGN_MEAN" }]
      }
    }
    "no-heartbeat" = {
      display_name = "No heartbeat metric for 10 minutes"
      condition_absent = {
        filter       = "metric.type=\"custom.googleapis.com/app/heartbeat\" AND resource.type=\"gce_instance\""
        duration     = "600s"
        aggregations = [{ alignment_period = "300s", per_series_aligner = "ALIGN_COUNT" }]
      }
    }
  }
}
```

> 💡 `combiner = "OR"` opens an incident if *any* condition trips — appropriate when the conditions
> represent independent failure modes for the same logical service.
</details>

<details><summary><strong>10 · combiner = AND_WITH_MATCHING_RESOURCE</strong></summary>

```hcl
module "alert_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-monitoring-alert-policy.git?ref=v1.0.0"

  display_name = "Same-instance CPU and disk pressure"
  combiner     = "AND_WITH_MATCHING_RESOURCE"

  conditions = {
    "high-cpu" = {
      display_name = "CPU above 80%"
      condition_threshold = {
        filter          = "metric.type=\"compute.googleapis.com/instance/cpu/utilization\" AND resource.type=\"gce_instance\""
        comparison      = "COMPARISON_GT"
        threshold_value = 0.8
        duration        = "300s"
        aggregations    = [{ alignment_period = "60s", per_series_aligner = "ALIGN_MEAN" }]
      }
    }
    "high-disk-write" = {
      display_name = "Disk write bytes above threshold"
      condition_threshold = {
        filter          = "metric.type=\"compute.googleapis.com/instance/disk/write_bytes_count\" AND resource.type=\"gce_instance\""
        comparison      = "COMPARISON_GT"
        threshold_value = 100000000
        duration        = "300s"
        aggregations    = [{ alignment_period = "60s", per_series_aligner = "ALIGN_RATE" }]
      }
    }
  }
}
```

> ℹ️ Unlike plain `AND`, `AND_WITH_MATCHING_RESOURCE` only opens an incident when both conditions
> are simultaneously true **for the same underlying resource** — useful when correlating two
> metrics that must both degrade on the *same* GCE instance, not just anywhere in the fleet.
</details>

<details><summary><strong>11 · Severity + documentation + custom deletion_policy</strong></summary>

```hcl
module "alert_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-monitoring-alert-policy.git?ref=v1.0.0"

  display_name    = "Critical: primary database CPU saturation"
  combiner        = "OR"
  severity        = "CRITICAL"
  deletion_policy = "PREVENT"

  conditions = {
    "db-cpu" = {
      display_name = "Cloud SQL CPU above 90%"
      condition_threshold = {
        filter          = "metric.type=\"cloudsql.googleapis.com/database/cpu/utilization\" AND resource.type=\"cloudsql_database\""
        comparison      = "COMPARISON_GT"
        threshold_value = 0.9
        duration        = "180s"
        aggregations    = [{ alignment_period = "60s", per_series_aligner = "ALIGN_MEAN" }]
      }
    }
  }

  documentation = {
    content   = "Primary database CPU has exceeded 90%% for 3 minutes. See runbook for scale-up steps."
    mime_type = "text/markdown"
    subject   = "CRITICAL: primary DB CPU saturation"
    links = [
      { display_name = "Runbook", url = "https://wiki.casey.internal/runbooks/db-cpu-saturation" }
    ]
  }
}
```

> 🔒 `deletion_policy = "PREVENT"` blocks any `destroy`/`apply` that would delete this policy — use
> for critical, always-on alerting controls where an accidental removal would be a compliance gap.
> `severity = "CRITICAL"` surfaces prominently on the Incident detail page and in notifications.
</details>

<details><summary><strong>12 · alert_strategy — auto_close, rate limit, and per-channel renotify</strong></summary>

```hcl
module "alert_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-monitoring-alert-policy.git?ref=v1.0.0"

  display_name = "API error rate"
  combiner     = "OR"

  conditions = {
    "api-error-rate" = {
      display_name = "5xx error rate above 5%"
      condition_threshold = {
        filter          = "metric.type=\"loadbalancing.googleapis.com/https/request_count\" AND resource.type=\"https_lb_rule\""
        comparison      = "COMPARISON_GT"
        threshold_value = 0.05
        duration        = "120s"
        aggregations    = [{ alignment_period = "60s", per_series_aligner = "ALIGN_RATE" }]
      }
    }
  }

  notification_channels = [
    "projects/casey-prod-observability/notificationChannels/1234567890123456789",
  ]

  alert_strategy = {
    auto_close = "1800s"
    notification_channel_strategy = {
      notification_channel_names = [
        "projects/casey-prod-observability/notificationChannels/1234567890123456789",
      ]
      renotify_interval = "3600s"
    }
    notification_prompts = ["OPENED", "CLOSED"]
  }
}
```

> ℹ️ `auto_close` closes an open incident automatically after this long with no further violating
> data — prevents a stale incident from staying open indefinitely after the underlying issue
> resolves without an explicit "closed" data point.
</details>

<details><summary><strong>13 · Custom timeouts and disabled policy (staged rollout)</strong></summary>

```hcl
module "alert_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-monitoring-alert-policy.git?ref=v1.0.0"

  display_name = "New alert — staged, not yet live"
  combiner     = "OR"
  enabled      = false

  conditions = {
    "high-cpu" = {
      display_name = "CPU above 80%"
      condition_threshold = {
        filter          = "metric.type=\"compute.googleapis.com/instance/cpu/utilization\" AND resource.type=\"gce_instance\""
        comparison      = "COMPARISON_GT"
        threshold_value = 0.8
        duration        = "300s"
        aggregations    = [{ alignment_period = "60s", per_series_aligner = "ALIGN_MEAN" }]
      }
    }
  }

  timeouts = {
    create = "10m"
    update = "10m"
    delete = "10m"
  }
}
```

> 💡 `enabled = false` creates the policy without it actively evaluating — a common pattern for
> staging a new alert definition ahead of a coordinated cutover, then flipping `enabled = true` in a
> follow-up apply once validated against real traffic.
</details>

<details><summary><strong>14 · Labels applied to the policy (user_labels naming gotcha)</strong></summary>

```hcl
module "alert_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-monitoring-alert-policy.git?ref=v1.0.0"

  display_name = "High CPU utilization"
  combiner     = "OR"

  conditions = {
    "high-cpu" = {
      display_name = "CPU above 80%"
      condition_threshold = {
        filter          = "metric.type=\"compute.googleapis.com/instance/cpu/utilization\" AND resource.type=\"gce_instance\""
        comparison      = "COMPARISON_GT"
        threshold_value = 0.8
        duration        = "300s"
        aggregations    = [{ alignment_period = "60s", per_series_aligner = "ALIGN_MEAN" }]
      }
    }
  }

  labels = {
    environment = "prod"
    team        = "platform"
  }
}
```

> ⚠️ `labels` here maps onto the resource's `user_labels` argument in `main.tf` — this resource has
> no `labels` argument of its own. See Architecture Notes before assuming otherwise from the raw
> provider docs.
</details>

<details><summary><strong>15 · 🏗️ End-to-end composition</strong></summary>

```hcl
module "project_services" {
  source = "git::https://github.com/microsoftexpert/terraform-google-project-services.git?ref=v1.0.0"

  # Enables monitoring.googleapis.com (and sqladmin.googleapis.com etc.)
  # — applied before every other module in this composition.
}

module "cloud_sql_instance" {
  source = "git::https://github.com/microsoftexpert/terraform-google-cloud-sql-instance.git?ref=v1.0.0"

  instance_name    = "prod-primary-db"
  database_version = "POSTGRES_16"
  region           = "us-east1"

  settings = {
    tier = "db-custom-4-16384"
  }

  depends_on = [module.project_services]
}

module "alert_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-google-monitoring-alert-policy.git?ref=v1.0.0"

  display_name = "Primary database CPU saturation"
  combiner     = "OR"
  severity     = "CRITICAL"

  conditions = {
    "db-cpu" = {
      display_name = "Cloud SQL CPU above 90%"
      condition_threshold = {
        # module.cloud_sql_instance.id embedded as a plain string in the
        # monitoring filter — informational reference only, not a
        # structural Terraform dependency (see Cross-Module Contract).
        filter          = "metric.type=\"cloudsql.googleapis.com/database/cpu/utilization\" AND resource.type=\"cloudsql_database\" AND resource.labels.database_id=\"${module.cloud_sql_instance.id}\""
        comparison      = "COMPARISON_GT"
        threshold_value = 0.9
        duration        = "180s"
        aggregations    = [{ alignment_period = "60s", per_series_aligner = "ALIGN_MEAN" }]
      }
    }
  }

  # Placeholder — no module in this catalog creates
  # google_monitoring_notification_channel resources yet (KNOWN GAP).
  notification_channels = [
    "projects/casey-prod-observability/notificationChannels/1234567890123456789",
  ]

  depends_on = [module.cloud_sql_instance]
}
```

> 💡 This wires `terraform-google-project-services` → `terraform-google-cloud-sql-instance` →
> `terraform-google-monitoring-alert-policy` in dependency order: APIs enabled first, then the database
> instance, then an alert policy whose `condition_threshold.filter` embeds
> `module.cloud_sql_instance.id` as a plain string to scope the metric filter to that specific
> instance.
>
> ℹ️ `notification_channels` above is a **placeholder string** — no module in this catalog creates
> `google_monitoring_notification_channel` resources yet (see Cross-Module Contract / Architecture
> Notes). Replace it with a real channel id obtained out-of-band before applying against a live
> project.
</details>

---

## 📥 Inputs

| Variable | Type | Required | Default | Notes |
|---|---|---|---|---|
| `display_name` | `string` | Yes | — | 1-512 Unicode characters |
| `combiner` | `string` | Yes | — | `AND` \| `OR` \| `AND_WITH_MATCHING_RESOURCE` |
| `conditions` | `map(object({...}))` | Yes | — | 1-6 keyed entries; exactly one condition-type object per entry (unenforced at plan time — see Architecture Notes) |
| `enabled` | `bool` | No | `true` | Secure-by-default extension — see Design Principles |
| `notification_channels` | `list(string)` | No | `[]` | Format `projects/[PROJECT_ID]/notificationChannels/[CHANNEL_ID]`; KNOWN CATALOG GAP |
| `alert_strategy` | `object({...})` | No | `null` | `auto_close`, `notification_rate_limit`, `notification_prompts`, `notification_channel_strategy` |
| `severity` | `string` | No | `null` | `CRITICAL` \| `ERROR` \| `WARNING` |
| `documentation` | `object({...})` | No | `null` | `content`, `mime_type`, `subject`, `links` (max 3) |
| `deletion_policy` | `string` | No | `"DELETE"` | `DELETE` \| `ABANDON` \| `PREVENT` |
| `labels` | `map(string)` | No | `{}` | Mapped to `user_labels` in main.tf — naming gotcha |
| `timeouts` | `object({ create, update, delete = optional(string) })` | No | `null` | All three supported, 20 min provider default each |

<details><summary><strong>Full variable schemas</strong></summary>

```hcl
variable "display_name" {
  type = string
  # 1-512 Unicode characters, enforced via validation {}
}

variable "combiner" {
  type = string
  # AND | OR | AND_WITH_MATCHING_RESOURCE, enforced via validation {}
}

variable "conditions" {
  type = map(object({
    display_name = string

    condition_threshold = optional(object({
      filter          = optional(string)
      duration        = string
      comparison      = string
      threshold_value = optional(number)
      trigger = optional(object({
        count   = optional(number)
        percent = optional(number)
      }))
      aggregations = optional(list(object({
        alignment_period     = optional(string)
        per_series_aligner   = optional(string)
        cross_series_reducer = optional(string)
        group_by_fields      = optional(list(string), [])
      })), [])
      denominator_filter = optional(string)
      denominator_aggregations = optional(list(object({
        alignment_period     = optional(string)
        per_series_aligner   = optional(string)
        cross_series_reducer = optional(string)
        group_by_fields      = optional(list(string), [])
      })), [])
      evaluation_missing_data = optional(string)
      forecast_options = optional(object({
        forecast_horizon = string
      }))
    }))

    condition_absent = optional(object({
      filter   = optional(string)
      duration = string
      aggregations = optional(list(object({
        alignment_period     = optional(string)
        per_series_aligner   = optional(string)
        cross_series_reducer = optional(string)
        group_by_fields      = optional(list(string), [])
      })), [])
      trigger = optional(object({
        count   = optional(number)
        percent = optional(number)
      }))
    }))

    condition_matched_log = optional(object({
      filter           = string
      label_extractors = optional(map(string), {})
    }))

    condition_monitoring_query_language = optional(object({
      query    = string
      duration = string
      trigger = optional(object({
        count   = optional(number)
        percent = optional(number)
      }))
      evaluation_missing_data = optional(string)
    }))

    condition_prometheus_query_language = optional(object({
      query                     = string
      duration                  = optional(string)
      evaluation_interval       = optional(string)
      labels                    = optional(map(string), {})
      rule_group                = optional(string)
      alert_rule                = optional(string)
      disable_metric_validation = optional(bool, false)
    }))

    condition_sql = optional(object({
      query = string
      minutes = optional(object({
        periodicity = number
      }))
      hourly = optional(object({
        periodicity   = number
        minute_offset = optional(number)
      }))
      daily = optional(object({
        periodicity = number
        execution_time = optional(object({
          hours   = optional(number)
          minutes = optional(number)
          seconds = optional(number)
          nanos   = optional(number)
        }))
      }))
      row_count_test = optional(object({
        comparison = string
        threshold  = string
      }))
      boolean_test = optional(object({
        column = string
      }))
    }))
  }))
  # 1-6 entries; per-condition-type closed-enum validations — see variables.tf
}

variable "enabled" {
  type    = bool
  default = true
}

variable "notification_channels" {
  type    = list(string)
  default = []
  # format regex enforced via validation {}
}

variable "alert_strategy" {
  type = object({
    auto_close = optional(string)
    notification_rate_limit = optional(object({
      period = optional(string)
    }))
    notification_prompts = optional(list(string), [])
    notification_channel_strategy = optional(object({
      notification_channel_names = optional(list(string), [])
      renotify_interval          = optional(string)
    }))
  })
  default = null
}

variable "severity" {
  type    = string
  default = null
  # CRITICAL | ERROR | WARNING, enforced via validation {}
}

variable "documentation" {
  type = object({
    content   = optional(string)
    mime_type = optional(string, "text/markdown")
    subject   = optional(string)
    links = optional(list(object({
      display_name = optional(string)
      url          = optional(string)
    })), [])
  })
  default = null
}

variable "deletion_policy" {
  type    = string
  default = "DELETE"
  # DELETE | ABANDON | PREVENT, enforced via validation {}
}

variable "labels" {
  type    = map(string)
  default = {}
  # GCP label format + <=64 entries, enforced via validation {}
}

variable "timeouts" {
  type = object({
    create = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = null
}
```
</details>

---

## 🧾 Outputs

| Output | Description |
|---|---|
| `id` | Policy resource id, format `{{name}}` |
| `name` | `projects/[PROJECT_ID]/alertPolicies/[ALERT_POLICY_ID]` |

No `self_link` row — confirmed absent from this resource's live schema. Neither output is
secret-bearing; no `sensitive = true` is applied to either.

---

## 🧠 Architecture Notes

- **Mutually-exclusive condition-type blocks — a real, undetected plan-only gap.** Each
 `conditions` entry accepts exactly one of six condition-type objects. This module's
 `variables.tf` deliberately does **not** add a cross-field `validation {}` block rejecting two
 populated condition-type objects on the same entry — the live schema itself has no such
 constraint, so adding one here would make this module's plan-time behavior diverge from the real
 API contract. A caller who supplies two will pass `validate`/`plan` and fail only at `apply`.
- **`user_labels`, not `labels`.** `var.labels` is wired to `user_labels = var.labels` in
 `main.tf`. This is intentional (house universal-tail convention), not a bug — do not "correct" it
 to `labels = var.labels`, which would be a plan-time type error since the resource has no such
 argument.
- **`notification_channels` is a KNOWN CATALOG GAP.** No module in this catalog creates
 `google_monitoring_notification_channel` resources. This module accepts plain id strings; an
 invalid or non-existent id is a plan-time no-op and an apply-time rejection. Flagged as a
 candidate future catalog addition.
- **No `self_link`.** Unlike most compute-family GCP resources in this library, this resource's
 Attributes Reference exports only `id` and `name` (plus a read-only `creation_record`).
- **`comparison` — schema accepts 6, API honors 2.** Both `condition_threshold.comparison` and
 `condition_sql.row_count_test.comparison` accept the full 6-value enum in the schema for
 backward-compatible state import, but the Monitoring API currently rejects anything besides
 `COMPARISON_GT`/`COMPARISON_LT` for new policies of these condition types.
- **`conditions` is a keyed map, never a list.** Removing one condition from the middle of a policy
 does not reindex/force-replace the remaining conditions, unlike a bare list with `count`.
- **IAM propagation lag.** `roles/monitoring.alertPolicyEditor` grants made immediately before this
 module applies can take up to ~60 seconds to propagate, per the house-wide note in this suite's conventions.

---

## 🧱 Design Principles

| Concern | Secure default | Opt-out (explicit) |
|---|---|---|
| Policy enabled state (`enabled`) | `true` — the provider's own default; an alerting control that silently defaults to disabled is the opposite of secure-by-default (extension to this suite's secure-by-default table — no pre-existing alert-policy row) | Caller sets `enabled = false` for a staged/not-yet-live policy (see example 13) |
| Resource deletion guard (`deletion_policy`) | `"DELETE"` — the provider's own default; standard Terraform-managed lifecycle | Caller sets `"PREVENT"` for critical, always-on alerting controls, or `"ABANDON"` to drop from state without an API call |
| Condition-type exclusivity | Not enforced by this module (see Architecture Notes) — matches the live schema's own lack of a local constraint | N/A — this is a genuine plan-only-posture limitation, not an opt-out |
| `notification_channels` existence | Not validated at plan time (no live API call from a plan-only library) | N/A |

---

## 🚀 Runbook

```powershell
cd terraform-google-monitoring-alert-policy
terraform init -backend=false
terraform validate
terraform fmt -check
```

Pin the module source to `?ref=v1.0.0` — never a branch. This library is plan-only from an
authoring session; a human applies from CI with valid Workload Identity Federation or ADC
credentials.

---

## 🧪 Testing

`terraform validate` confirms internal type and reference consistency (the `combiner`/`severity`/
`deletion_policy` closed-enum `validation {}` blocks, the `conditions` object schema, correct
resource/output wiring). `terraform fmt -check` confirms canonical formatting. Neither can catch:

- Two populated condition-type objects on the same `conditions` entry (a genuine API-level
 rejection — see Architecture Notes).
- An invalid or non-existent `notification_channels` id.
- The Monitoring API's narrower acceptance of `comparison` values (`COMPARISON_GT`/`COMPARISON_LT`
 only, despite the 6-value schema enum).

Only a real `terraform plan`/`apply` against a live project, with valid credentials, exercises those
paths — that step belongs to the consuming CI pipeline, not this authoring session.

---

## 💬 Example Output

```
$ terraform output

id = "projects/casey-prod-observability/alertPolicies/1234567890123456789"
name = "projects/casey-prod-observability/alertPolicies/1234567890123456789"
```

---

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `apply` fails with a condition validation error mentioning multiple condition types | Two condition-type objects (e.g. `condition_threshold` and `condition_absent`) were populated on the same `conditions` entry | Supply exactly one condition-type object per entry — this module's `validate`/`plan` cannot catch this, only `apply` does |
| `apply` fails with an invalid/non-existent notification channel error | A `notification_channels` entry does not reference a real, existing channel | Confirm the channel id via `gcloud beta monitoring channels list` or Cloud Console before applying |
| `apply` fails with a `comparison` rejection despite `validate` passing | `comparison` set to one of the 4 schema-only values (`COMPARISON_GE`, `COMPARISON_LE`, `COMPARISON_EQ`, `COMPARISON_NE`) on a new policy | Use `COMPARISON_GT` or `COMPARISON_LT` — the only two values the Monitoring API currently honors for `condition_threshold`/`condition_sql.row_count_test` |
| `plan` fails with a `conditions` length validation error | Fewer than 1 or more than 6 entries in `var.conditions` | Supply between 1 and 6 keyed entries |
| `plan` fails with a `labels` format validation error | A label key/value used uppercase letters, started with a digit, or exceeded 63 characters | Use lowercase letters, numbers, underscores, hyphens only; keys must start with a letter |
| Raw provider docs mention `labels` but `variables.tf` has no matching argument on the resource | This resource's real argument is `user_labels`; this module intentionally exposes `labels` and maps it internally | Confirmed, not a bug — see Architecture Notes |
| `destroy` fails with a deletion-prevented error | `deletion_policy = "PREVENT"` is set | Set `deletion_policy = "DELETE"` explicitly and re-apply before the subsequent destroy will succeed |

---

## 🔗 Related Docs

- [`google_monitoring_alert_policy` provider resource reference](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/monitoring_alert_policy)
- `terraform-google-project-services` (must enable `monitoring.googleapis.com` before this module applies)
- `terraform-google-compute-instance`, `terraform-google-gke-cluster`, `terraform-google-cloud-sql-instance` (common
 sources of resource identifiers referenced inside `conditions.*.filter` strings)
- This module's [`SCOPE.md`](./SCOPE.md)
