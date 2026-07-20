terraform {
 required_version = ">= 1.5.0"

 required_providers {
 servicenow = {
 source = "tylerhatton/servicenow"
 version = "0.11.0" # pin EXACTLY while the provider is pre-1.0
 }
 }
}

# NOTE: This module declares only the provider REQUIREMENT. It intentionally
# contains no `provider "servicenow" {}` block — the root/caller configures the
# instance and basic-auth credentials (from SERVICENOW_* env vars / secret store)
# so the module stays composable across instances (dev / test / prod).
