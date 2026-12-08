locals {
  managed_rulesets = {
    exposed_credentials = "c2e184081120413c86c3ab7e14069605"
    cloudflare_managed  = "efb7b8c949ac4650a09736fc376e9aee"
    owasp_core          = "4814384a9e5d4991b9815dcfc25d2f1f"
  }
}

resource "cloudflare_ruleset" "waf_custom" {
  zone_id = local.zone_id
  name    = "default"
  kind    = "zone"
  phase   = "http_request_firewall_custom"

  rules = [
    {
      ref         = "block_countries"
      description = "Block countries outside Five Eyes"
      expression  = "(not ip.src.country in {\"US\" \"CA\" \"GB\" \"AU\" \"NZ\"})"
      action      = "block"
    },
  ]
}

resource "cloudflare_ruleset" "waf_managed" {
  zone_id = local.zone_id
  name    = "default"
  kind    = "zone"
  phase   = "http_request_firewall_managed"

  rules = [
    {
      ref         = "exposed_credentials"
      description = "Cloudflare Exposed Credentials Check"
      expression  = "true"
      action      = "execute"
      action_parameters = {
        id      = local.managed_rulesets.exposed_credentials
        version = "latest"
      }
    },
    {
      ref         = "cloudflare_managed"
      description = "Cloudflare Managed Ruleset"
      expression  = "true"
      action      = "execute"
      action_parameters = {
        id      = local.managed_rulesets.cloudflare_managed
        version = "latest"
      }
    },
    {
      ref         = "owasp_core"
      description = "Cloudflare OWASP Core Ruleset: paranoia level 1"
      expression  = "true"
      action      = "execute"
      action_parameters = {
        id      = local.managed_rulesets.owasp_core
        version = "latest"
        overrides = {
          categories = [
            { category = "paranoia-level-2", enabled = false },
            { category = "paranoia-level-3", enabled = false },
            { category = "paranoia-level-4", enabled = false },
          ]
        }
      }
    },
  ]
}
