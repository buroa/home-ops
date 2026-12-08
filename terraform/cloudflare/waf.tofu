locals {
  allowed_countries = join(" ", formatlist("\"%s\"", ["US", "CA", "GB", "AU", "NZ"]))

  # GitHub (36459) and Microsoft (8075), which hosts GitHub Actions and webhooks
  github_asns = join(" ", [36459, 8075])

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
      expression  = "(not ip.src.country in {${local.allowed_countries}})"
      action      = "block"
    },
    {
      ref         = "flux_webhook_github_only"
      description = "flux-webhook.k13.dev: GitHub networks only"
      expression  = "(http.host eq \"flux-webhook.k13.dev\" and not ip.src.asnum in {${local.github_asns}} and not (starts_with(http.user_agent, \"Gatus/\") and http.request.uri.path eq \"/hook/\"))"
      action      = "block"
    },
    {
      ref         = "kritika_hooks_github_only"
      description = "kritika.k13.dev: GitHub networks only on /hooks/"
      expression  = "(http.host eq \"kritika.k13.dev\" and starts_with(http.request.uri.path, \"/hooks/\") and not ip.src.asnum in {${local.github_asns}})"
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
            for level in [2, 3, 4] : { category = "paranoia-level-${level}", enabled = false }
          ]
        }
      }
    },
  ]
}
