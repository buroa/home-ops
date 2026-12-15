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
      ref         = "open_proxies"
      description = "Block Cloudflare's list of open proxies"
      action      = "block"
      expression  = "ip.src in $cf.open_proxies"
    },
    {
      ref         = "webhook_signature"
      description = "Webhooks: require the GitHub signature, except on the /hook/ health check"
      action      = "block"

      expression = trimspace(<<-EOT
        not has_key(http.request.headers, "x-hub-signature-256")
        and (
          (http.host eq "flux-webhook.k13.dev" and http.request.uri.path ne "/hook/")
          or (http.host eq "kritika.k13.dev" and starts_with(http.request.uri.path, "/hooks/"))
        )
      EOT
      )
    },
    {
      ref         = "id_api_key"
      description = "id.k13.dev: block API key requests from the internet"
      action      = "block"

      expression = trimspace(<<-EOT
        http.host eq "id.k13.dev"
        and has_key(http.request.headers, "x-api-key")
      EOT
      )
    },
    {
      ref         = "attack_score"
      description = "Block requests the WAF scores as an attack"
      action      = "block"
      expression  = "cf.waf.score le 20"
    },
    {
      ref         = "silo_skip_bot_fight"
      description = "silo.k13.dev: skip Super Bot Fight Mode, which scores Roku clients as bots"
      action      = "skip"
      expression  = "http.host eq \"silo.k13.dev\""

      action_parameters = {
        phases = ["http_request_sbfm"]
      }

      logging = {
        enabled = false
      }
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
      action      = "execute"
      expression  = "true"

      action_parameters = {
        id      = local.managed_rulesets.exposed_credentials
        version = "latest"
      }
    },
    {
      ref         = "cloudflare_managed"
      description = "Cloudflare Managed Ruleset"
      action      = "execute"
      expression  = "true"

      action_parameters = {
        id      = local.managed_rulesets.cloudflare_managed
        version = "latest"
      }
    },
    {
      ref         = "owasp_core"
      description = "Cloudflare OWASP Core Ruleset: paranoia level 1"
      action      = "execute"
      expression  = "true"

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

resource "cloudflare_leaked_credential_check" "this" {
  zone_id = local.zone_id
  enabled = true
}

resource "cloudflare_bot_management" "this" {
  zone_id = local.zone_id

  ai_bots_protection        = "block"
  is_robots_txt_managed     = true
  sbfm_definitely_automated = "block"
}
