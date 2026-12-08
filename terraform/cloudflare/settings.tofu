locals {
  zone_settings = {
    # TLS
    ssl = "origin_pull"

    # Older Android TV and smart TV clients still connect to Silo on TLS 1.2
    min_tls_version = "1.2"
    tls_1_3         = "zrt"
    "0rtt"          = "on"

    always_use_https = "on"
    security_header = {
      strict_transport_security = {
        enabled            = true
        max_age            = 15552000
        include_subdomains = true
        preload            = false
        nosniff            = false
      }
    }

    # Transport
    http3              = "on"
    proxy_read_timeout = "900"

    # Cache
    browser_cache_ttl           = 0
    sort_query_string_for_cache = "on"
    webp                        = "on"
  }
}

resource "cloudflare_zone_setting" "this" {
  for_each = local.zone_settings

  zone_id    = local.zone_id
  setting_id = each.key
  value      = each.value
}

resource "cloudflare_zone_dnssec" "this" {
  zone_id = local.zone_id
  status  = "active"
}

resource "cloudflare_leaked_credential_check" "this" {
  zone_id = local.zone_id
  enabled = true
}

resource "cloudflare_url_normalization_settings" "this" {
  zone_id = local.zone_id
  type    = "cloudflare"
  scope   = "both"
}

resource "cloudflare_bot_management" "this" {
  zone_id = local.zone_id

  ai_bots_protection    = "block"
  is_robots_txt_managed = true
}
