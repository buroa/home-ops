locals {
  internal = ["local", "trusted"]

  zones = {
    Servers = ["servers", "services"]
    IoT     = ["iot"]
    Guest   = []
  }

  allow = {
    Internal = ["Servers", "IoT"]
    Servers  = ["Servers", "IoT"]
    Vpn      = ["Servers", "IoT"]
  }

  gateway_services = {
    DNS  = { protocol = "tcp_udp", port = "53" }
    DHCP = { protocol = "udp", port = "67" }
    NTP  = { protocol = "udp", port = "123" }
    mDNS = { protocol = "udp", port = "5353" }
    ICMP = { protocol = "icmp" }
  }

  gateway_zones = ["IoT", "Guest"]

  zone_ids = merge(
    { for name, zone in unifi_firewall_zone.this : name => zone.id },
    { for name, zone in data.unifi_firewall_zone.builtin : name => zone.id },
  )
}

resource "unifi_firewall_zone" "this" {
  for_each = merge(local.zones, { Hotspot = ["guest"] })

  name        = each.key
  network_ids = sort([for network in each.value : unifi_network.this[network].id])
}

resource "unifi_firewall_zone" "internal" {
  name        = "Internal"
  network_ids = sort([for network in local.internal : unifi_network.this[network].id])

  # A network changes zone only after the policies for its new zone exist
  depends_on = [unifi_firewall_zone.this, unifi_firewall_policy.allow]
}

data "unifi_firewall_zone" "builtin" {
  for_each = toset(["External", "Gateway", "Internal", "Vpn"])

  name = each.key
}

resource "unifi_firewall_policy" "allow" {
  for_each = merge([
    for source, destinations in local.allow : {
      for destination in destinations : "${source} to ${destination}" => {
        source      = source
        destination = destination
      }
    }
  ]...)

  name                 = "Allow ${each.key}"
  action               = "ALLOW"
  protocol             = "all"
  create_allow_respond = true

  source = {
    zone_id         = local.zone_ids[each.value.source]
    matching_target = "ANY"
  }
  destination = {
    zone_id         = local.zone_ids[each.value.destination]
    matching_target = "ANY"
  }
}

resource "unifi_firewall_policy" "gateway" {
  for_each = merge([
    for zone in local.gateway_zones : {
      for name, service in local.gateway_services : "${zone} to Gateway ${name}" => {
        zone    = zone
        service = service
      }
    }
  ]...)

  name     = "Allow ${each.key}"
  action   = "ALLOW"
  protocol = each.value.service.protocol

  source = {
    zone_id         = local.zone_ids[each.value.zone]
    matching_target = "ANY"
  }
  destination = {
    zone_id            = local.zone_ids["Gateway"]
    matching_target    = "ANY"
    port_matching_type = can(each.value.service.port) ? "SPECIFIC" : "ANY"
    port               = try(each.value.service.port, null)
  }
}

resource "unifi_firewall_policy" "iot_gateway_cameras" {
  name     = "Allow IoT to Gateway Cameras"
  action   = "ALLOW"
  protocol = "all"

  source = {
    zone_id         = local.zone_ids["IoT"]
    matching_target = "CLIENT"
    client_macs = [
      local.clients.iot["entry-camera"].mac,
      local.clients.iot["server-camera"].mac,
    ]
  }
  destination = {
    zone_id         = local.zone_ids["Gateway"]
    matching_target = "ANY"
  }
}

resource "unifi_firewall_policy" "gateway_block" {
  for_each = toset(local.gateway_zones)

  name        = "Block ${each.key} to Gateway"
  description = "New connections only, so replies to the gateway still pass"
  action      = "BLOCK"
  protocol    = "all"
  logging     = true

  connection_state_type = "CUSTOM"
  connection_states     = ["NEW"]

  source = {
    zone_id         = local.zone_ids[each.key]
    matching_target = "ANY"
  }
  destination = {
    zone_id         = local.zone_ids["Gateway"]
    matching_target = "ANY"
  }

  # UniFi orders policies by creation, so the block must be created after the allows it follows
  depends_on = [
    unifi_firewall_policy.gateway,
    unifi_firewall_policy.iot_gateway_cameras,
  ]
}

resource "unifi_firewall_policy" "guest_envoy_external" {
  name                 = "Allow Guest to Envoy External"
  description          = "Split DNS sends public hostnames to this address on every network"
  action               = "ALLOW"
  protocol             = "tcp_udp"
  create_allow_respond = true

  source = {
    zone_id         = local.zone_ids["Guest"]
    matching_target = "ANY"
  }
  destination = {
    zone_id            = local.zone_ids["Servers"]
    matching_target    = "IP"
    ips                = [local.services.envoy-external]
    port_matching_type = "SPECIFIC"
    port               = "80,443"
  }
}

resource "unifi_firewall_policy" "external_gateway_icmp" {
  name       = "Allow External to Gateway ICMP"
  action     = "ALLOW"
  protocol   = "icmp"
  ip_version = "IPV4"

  source = {
    zone_id         = local.zone_ids["External"]
    matching_target = "ANY"
  }
  destination = {
    zone_id         = local.zone_ids["Gateway"]
    matching_target = "ANY"
  }
}

moved {
  from = unifi_firewall_policy.iot_gateway["DNS"]
  to   = unifi_firewall_policy.gateway["IoT to Gateway DNS"]
}

moved {
  from = unifi_firewall_policy.iot_gateway["DHCP"]
  to   = unifi_firewall_policy.gateway["IoT to Gateway DHCP"]
}

moved {
  from = unifi_firewall_policy.iot_gateway["NTP"]
  to   = unifi_firewall_policy.gateway["IoT to Gateway NTP"]
}

moved {
  from = unifi_firewall_policy.iot_gateway["mDNS"]
  to   = unifi_firewall_policy.gateway["IoT to Gateway mDNS"]
}

moved {
  from = unifi_firewall_policy.iot_gateway["ICMP"]
  to   = unifi_firewall_policy.gateway["IoT to Gateway ICMP"]
}

moved {
  from = unifi_firewall_policy.iot_gateway_block
  to   = unifi_firewall_policy.gateway_block["IoT"]
}
