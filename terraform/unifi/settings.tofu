locals {
  # Networks with mDNS enabled also get the gateway mDNS proxy and IGMP snooping
  multicast_network_ids = [for name, network in local.networks : unifi_network.this[name].id if try(network.mdns, false)]
}

resource "unifi_setting" "this" {
  global_switch = {
    jumboframe_enabled = true
    stp_version        = "rstp"
  }

  mdns = {
    mode                    = "all"
    enabled_for             = "some"
    enabled_for_network_ids = local.multicast_network_ids
  }

  igmp_snooping = {
    enabled     = true
    network_ids = local.multicast_network_ids
  }

  auto_speedtest = {
    enabled   = true
    cron_expr = "0 3 * * *"
  }
}

import {
  to = unifi_setting.this
  id = "default"
}
