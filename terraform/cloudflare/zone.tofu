locals {
  zone_settings = {
    ssl              = "origin_pull"
    always_use_https = "on"
    tls_1_3          = "on"
    "0rtt"           = "off"

    # Older Android TV and smart TV clients still connect to Silo on TLS 1.2
    min_tls_version = "1.2"

    security_header = {
      strict_transport_security = {
        enabled            = true
        max_age            = 31536000
        include_subdomains = true
        preload            = false
        nosniff            = false
      }
    }

    http3              = "on"
    proxy_read_timeout = "900"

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

resource "cloudflare_managed_transforms" "this" {
  zone_id = local.zone_id

  managed_request_headers = []
  managed_response_headers = [
    { id = "add_security_headers", enabled = true },
    { id = "remove_x-powered-by_header", enabled = true },
  ]
}

resource "cloudflare_url_normalization_settings" "this" {
  zone_id = local.zone_id
  type    = "cloudflare"
  scope   = "both"
}
