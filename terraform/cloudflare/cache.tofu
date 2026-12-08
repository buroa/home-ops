resource "cloudflare_ruleset" "cache" {
  zone_id = local.zone_id
  name    = "default"
  kind    = "zone"
  phase   = "http_request_cache_settings"

  rules = [
    {
      ref         = "silo_artwork"
      description = "silo.k13.dev: cache artwork for a year"
      action      = "set_cache_settings"

      expression = trimspace(<<-EOT
        http.host eq "silo.k13.dev"
        and starts_with(http.request.uri.path, "/api/v2/artwork/")
      EOT
      )

      action_parameters = {
        cache = true
        cache_key = {
          custom_key = {
            query_string = {
              exclude = { all = true }
            }
          }
        }
        edge_ttl = {
          mode = "respect_origin"
          status_code_ttl = [
            {
              status_code_range = { from = 200, to = 299 }
              value             = 31536000
            },
            {
              status_code_range = { from = 300 }
              value             = -1
            },
          ]
        }
      }
    },
  ]
}

resource "cloudflare_argo_tiered_caching" "this" {
  zone_id = local.zone_id
  value   = "on"
}

resource "cloudflare_tiered_cache" "this" {
  zone_id = local.zone_id
  value   = "on"
}

resource "cloudflare_regional_tiered_cache" "this" {
  zone_id = local.zone_id
  value   = "on"
}

resource "cloudflare_zone_cache_reserve" "this" {
  zone_id = local.zone_id
  value   = "on"
}

resource "cloudflare_argo_smart_routing" "this" {
  zone_id = local.zone_id
  value   = "on"
}
