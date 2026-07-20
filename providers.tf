terraform {
 required_version = ">= 1.12.0"

 required_providers {
 google = {
 source = "hashicorp/google"
 version = "~> 7.0"
 }
 }
}

# No provider "google" {} block — the caller's root module configures the
# google provider (project, region/zone, and authentication via ADC, Workload
# Identity Federation, or a service account key supplied out-of-band). See
# this suite's "Authentication model" convention.
