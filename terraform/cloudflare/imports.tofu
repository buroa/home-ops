import {
  to = cloudflare_ruleset.waf_custom
  id = "zones/${local.zone_id}/d932b6d9d94b4f07ab14a695af8fa74d"
}

import {
  to = cloudflare_ruleset.waf_managed
  id = "zones/${local.zone_id}/23c51e760f86415b9ff2f6554f8daabd"
}

import {
  to = cloudflare_ruleset.ratelimit
  id = "zones/${local.zone_id}/0546e8aeea2a46af80e0bd8d28eb631e"
}

import {
  to = cloudflare_ruleset.cache
  id = "zones/${local.zone_id}/fcb93de9029e4ec780ffb6b95feec1f7"
}

import {
  for_each = local.zone_settings
  to       = cloudflare_zone_setting.this[each.key]
  id       = "${local.zone_id}/${each.key}"
}

import {
  to = cloudflare_zone_dnssec.this
  id = local.zone_id
}

import {
  to = cloudflare_leaked_credential_check.this
  id = local.zone_id
}

import {
  to = cloudflare_argo_tiered_caching.this
  id = local.zone_id
}

import {
  to = cloudflare_tiered_cache.this
  id = local.zone_id
}

import {
  to = cloudflare_regional_tiered_cache.this
  id = local.zone_id
}

import {
  to = cloudflare_zone_cache_reserve.this
  id = local.zone_id
}

import {
  to = cloudflare_argo_smart_routing.this
  id = local.zone_id
}

import {
  to = cloudflare_ruleset.compression
  id = "zones/${local.zone_id}/88db8b063c834282851e97a9b0a3b009"
}

import {
  to = cloudflare_url_normalization_settings.this
  id = local.zone_id
}

import {
  to = cloudflare_bot_management.this
  id = local.zone_id
}
