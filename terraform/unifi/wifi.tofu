locals {
  wifi_passwords = data.onepassword_item.unifi.section_map["wifi"].field_map

  # The built-in client group every WLAN uses
  default_user_group_id = "6be2e5a5-9751-40a9-8b1c-b5200da3ce2c"

  wlans = {
    secure = {
      name     = "k³-secure"
      network  = "trusted"
      bands    = ["2g", "5g", "6g"]
      wpa3     = true
      password = "WIFI_SECURE_PASSWORD"
    }
    # One SSID, two passwords: each password places the client on its own network.
    # Per-password networks need WPA2.
    guest = {
      name    = "k³-guest"
      network = "local"
      bands   = ["2g", "5g"]
      wpa3    = false
      keys = [
        { network = "iot", password = "WIFI_IOT_PASSWORD" },
        { network = "guest", password = "WIFI_GUEST_PASSWORD" },
      ]
    }
  }
}

resource "unifi_wlan" "this" {
  for_each = local.wlans

  name          = each.value.name
  network_id    = unifi_network.this[each.value.network].id
  user_group_id = local.default_user_group_id

  # Security
  security = "wpapsk"
  pmf_mode = each.value.wpa3 ? "required" : "optional"
  wpa3 = {
    support      = each.value.wpa3
    fast_roaming = each.value.wpa3
  }
  group_rekey  = 3600
  hide_ssid    = false
  l2_isolation = false

  # Write-only: the password is sent only when passphrase_wo_version is set or raised
  passphrase_wo = try(local.wifi_passwords[each.value.password].value, null)

  private_preshared_keys_enabled = can(each.value.keys)
  private_preshared_keys = !can(each.value.keys) ? null : [
    for key in each.value.keys : {
      network_id = unifi_network.this[key.network].id
      password   = local.wifi_passwords[key.password].value
    }
  ]

  # Radio
  wlan_bands                = each.value.bands
  minimum_data_rate_2g_kbps = 1000
  minimum_data_rate_5g_kbps = 6000
  no2ghz_oui                = false
  mlo_enabled               = false

  # Roaming
  fast_roaming_enabled = true
  bss_transition       = true
  iapp_enabled         = true

  # Multicast and power save
  multicast_enhance = true
  proxy_arp         = true
  uapsd             = true
  enhanced_iot      = false
}

moved {
  from = unifi_wlan.secure
  to   = unifi_wlan.this["secure"]
}

moved {
  from = unifi_wlan.guest
  to   = unifi_wlan.this["guest"]
}
