locals {
  wifi_passwords = data.onepassword_item.unifi.section_map["wifi"].field_map

  # The built-in client group every WLAN uses
  default_user_group_id = "6be2e5a5-9751-40a9-8b1c-b5200da3ce2c"
}

resource "unifi_wlan" "secure" {
  name          = "k³-secure"
  security      = "wpapsk"
  network_id    = unifi_network.this["trusted"].id
  user_group_id = local.default_user_group_id
  wlan_bands    = ["2g", "5g", "6g"]
  pmf_mode      = "required"

  # Write-only: the password is sent only when passphrase_wo_version is set or raised
  passphrase_wo = local.wifi_passwords["WIFI_SECURE_PASSWORD"].value

  wpa3 = {
    support      = true
    fast_roaming = true
  }
}

# One SSID, two passwords: each password places the client on its own network
resource "unifi_wlan" "guest" {
  name          = "k³-guest"
  security      = "wpapsk"
  network_id    = unifi_network.this["local"].id
  user_group_id = local.default_user_group_id
  wlan_bands    = ["2g", "5g"]
  pmf_mode      = "optional"

  private_preshared_keys_enabled = true
  private_preshared_keys = [
    {
      network_id = unifi_network.this["iot"].id
      password   = local.wifi_passwords["WIFI_IOT_PASSWORD"].value
    },
    {
      network_id = unifi_network.this["guest"].id
      password   = local.wifi_passwords["WIFI_GUEST_PASSWORD"].value
    },
  ]
}

import {
  to = unifi_wlan.secure
  id = "3195f4e2-d092-450e-9af7-61991dacbf83"
}

import {
  to = unifi_wlan.guest
  id = "49a17a43-f534-4570-b97a-50713c69cf6e"
}
