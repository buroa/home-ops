# Every /24 uses the same layout:
#   .2-.4     reserved
#   .5-.9     infrastructure
#   .10-.99   reservations, in blocks of ten by device class
#   .100-.199 DHCP pool
#   .200-.254 addresses set on the device itself
#
# The key is the hostname: the name shown in UniFi and the local DNS record under .internal.
# Set ap to lock a wireless client to one access point.
locals {
  clients = {
    # UniFi's own devices
    local = {
      usw-aggregation = { host = 5, mac = "8c:30:66:f0:ba:e5" }
      usw-poe         = { host = 6, mac = "90:41:b2:48:6c:58" }
      pdu             = { host = 7, mac = "d8:b3:70:5c:22:99" }

      family-ap  = { host = 10, mac = "1c:6a:1b:11:d6:17" }
      primary-ap = { host = 11, mac = "1c:6a:1b:11:d3:93" }
      office-ap  = { host = 12, mac = "1c:6a:1b:12:1c:85" }
      garage-ap  = { host = 13, mac = "84:78:48:84:24:12" }
    }

    servers = {
      tank              = { host = 5, mac = "a2:8d:d9:23:7b:d3" }
      ups               = { host = 6, mac = "00:c0:b7:96:c0:1b" }
      zigbee-controller = { host = 7, mac = "fc:e8:c0:f8:6d:cb" }

      m0 = { host = 10, mac = "58:47:ca:7f:e4:f6" }
      m1 = { host = 11, mac = "58:47:ca:7f:d4:32" }
      m2 = { host = 12, mac = "58:47:ca:7f:d4:56" }

      # Talos cannot PXE boot over the bond, so each node boots from a third NIC,
      # then disables it
      m0-pxe = { host = 13, mac = "58:47:ca:7f:e4:f7" }
      m1-pxe = { host = 14, mac = "58:47:ca:7f:d4:33" }
      m2-pxe = { host = 15, mac = "58:47:ca:7f:d4:57" }

      m0-kvm    = { host = 20, mac = "30:52:53:04:9b:cf" }
      m1-kvm    = { host = 21, mac = "30:52:53:0c:6d:29" }
      m2-kvm    = { host = 22, mac = "30:52:53:00:fc:b1" }
      tank-ipmi = { host = 23, mac = "9c:6b:00:e2:35:d6" }

      dev = { host = 30, mac = "00:a0:98:17:a9:1c" }
    }

    trusted = {
      family-appletv  = { host = 10, mac = "60:65:25:f2:aa:1c" }
      primary-appletv = { host = 11, mac = "8c:26:aa:e5:4f:c6", ap = "primary" }
      guest-appletv   = { host = 12, mac = "8c:26:aa:de:fc:9e", ap = "office" }

      # 192.168.1.20 is the factory fallback address of UniFi devices,
      # and the controller refuses to reserve it
      family-sonos-sub   = { host = 21, mac = "c4:38:75:d5:e2:a8" }
      primary-sonos      = { host = 22, mac = "80:4a:f2:ae:b0:6e" }
      primary-bath-sonos = { host = 23, mac = "80:4a:f2:a9:71:df" }
      portable-sonos     = { host = 24, mac = "c4:38:75:cd:e3:96" }
      family-sonos       = { host = 25, mac = "74:ca:60:40:00:fc" }
    }

    iot = {
      xbox       = { host = 10, mac = "20:16:42:2f:42:63" }
      family-tv  = { host = 11, mac = "34:19:4d:3d:99:d8", ap = "family" }
      primary-tv = { host = 12, mac = "34:e6:e6:cb:f7:56", ap = "primary" }

      entry-camera  = { host = 20, mac = "90:41:b2:38:50:d2", ap = "family" }
      server-camera = { host = 21, mac = "90:41:b2:38:4e:08", ap = "office" }

      refrigerator = { host = 30, mac = "68:a4:0e:76:f0:85", ap = "family" }
      dishwasher   = { host = 31, mac = "38:b4:d3:88:bb:c6", ap = "family" }
      oven         = { host = 32, mac = "88:e7:12:44:02:2e", ap = "family" }
      washer       = { host = 33, mac = "30:34:db:27:40:4a", ap = "office" }
      dryer        = { host = 34, mac = "30:34:db:68:35:6e", ap = "office" }
      ice-maker    = { host = 35, mac = "fc:b9:7e:5f:cd:0d", ap = "family" }
      printer      = { host = 36, mac = "08:f9:7e:54:20:b0", ap = "office" }
      kettle       = { host = 37, mac = "8c:4b:14:9d:18:f8", ap = "family" }

      thermostat   = { host = 50, mac = "3c:31:74:df:bc:d6", ap = "family" }
      garage-door  = { host = 51, mac = "cc:6a:10:c6:5a:b6", ap = "garage" }
      water-heater = { host = 52, mac = "04:78:63:32:3d:a8", ap = "office" }

      tesla         = { host = 60, mac = "0c:29:8f:cf:a2:9e", ap = "garage" }
      tesla-charger = { host = 61, mac = "90:e6:43:0c:96:38", ap = "garage" }
    }
  }

  clients_by_hostname = merge([
    for network, hosts in local.clients : {
      for hostname, client in hosts : hostname => merge(client, { network = network })
    }
  ]...)
}

resource "unifi_client" "this" {
  for_each = local.clients_by_hostname

  mac                 = each.value.mac
  name                = each.key
  fixed_ip            = cidrhost(local.networks[each.value.network].subnet, each.value.host)
  fixed_ip_network_id = unifi_network.this[each.value.network].id
  local_dns_record    = "${each.key}.internal"
  fixed_ap_mac        = try(local.clients.local["${each.value.ap}-ap"].mac, null)
}
