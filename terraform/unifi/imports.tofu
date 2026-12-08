import {
  for_each = {
    local    = "52b7e4d9-c20d-457a-b179-34cea73e249a"
    servers  = "8ee22583-8516-4507-969f-d04049a61fa6"
    iot      = "61b4c38c-a991-410a-b66e-9eef078efd2c"
    services = "d5d71a03-b7d9-4d8b-b586-da1f9e3edef5"
    trusted  = "4bf68c5b-42fb-4563-be7e-8159cc2faf8e"
    guest    = "4f58be1f-ed2e-4744-b800-3111f877e509"
  }
  to = unifi_network.this[each.key]
  id = each.value
}

import {
  for_each = {
    Internal = "055d8074-7973-4522-8a94-e87616524293"
    Hotspot  = "7304a895-aa72-42b4-9411-e8bafc8389d7"
  }
  to = unifi_firewall_zone.this[each.key]
  id = each.value
}

import {
  to = unifi_firewall_policy.allow_icmp
  id = "5a034039-a4a1-4eca-9c24-bf25b5361e78"
}

import {
  for_each = {
    Xbox        = "c0b45e27-1c1c-4f2c-b551-c6918808cbe2"
    qBittorrent = "8e3ebc83-5c5c-4b58-978d-f607a500f92a"
  }
  to = unifi_port_forward.this[each.key]
  id = each.value
}

import {
  # The UniFi devices on LOCAL have no client entry yet, so their reservations are created
  for_each = { for hostname, client in local.clients_by_hostname : hostname => client if client.network != "local" }
  to       = unifi_client.this[each.key]
  id       = each.value.mac
}
