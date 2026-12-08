locals {
  # LOCAL and TRUSTED stay in the built-in Internal zone, which allows traffic between its networks
  internal = ["local", "trusted"]

  zones = {
    Servers = ["servers", "services"]
    IoT     = ["iot"]
  }

  # UniFi's defaults for a custom zone: it may reach External and Gateway, the gateway may
  # reach it, and everything else is blocked, including traffic inside the zone.
  #
  # A BLOCK policy must match new connections only. User policies are evaluated before
  # UniFi's generated reply rules, so a block on every state also drops reply traffic.

  # Source zone => zones it may open connections to. Replies are always allowed back.
  allow = {
    Internal = ["Servers", "IoT"]
    # Servers to Servers covers traffic routed between SERVERS and SERVICES
    Servers = ["Servers", "IoT"]
    Vpn     = ["Servers", "IoT"]
  }

  # The only gateway services IoT devices may use
  iot_gateway_services = {
    DNS  = { protocol = "tcp_udp", port = "53" }
    DHCP = { protocol = "udp", port = "67" }
    NTP  = { protocol = "udp", port = "123" }
    mDNS = { protocol = "udp", port = "5353" }
  }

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

resource "unifi_firewall_policy" "iot_gateway" {
  for_each = local.iot_gateway_services

  name     = "Allow IoT to Gateway ${each.key}"
  action   = "ALLOW"
  protocol = each.value.protocol

  source = {
    zone_id         = local.zone_ids["IoT"]
    matching_target = "ANY"
  }
  destination = {
    zone_id            = local.zone_ids["Gateway"]
    matching_target    = "ANY"
    port_matching_type = "SPECIFIC"
    port               = each.value.port
  }
}

# The Protect cameras stream to and are managed by the gateway
resource "unifi_firewall_policy" "iot_gateway_cameras" {
  name     = "Allow Cameras to Gateway"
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

resource "unifi_firewall_policy" "iot_gateway_icmp" {
  name     = "Allow IoT to Gateway ICMP"
  action   = "ALLOW"
  protocol = "icmp"

  source = {
    zone_id         = local.zone_ids["IoT"]
    matching_target = "ANY"
  }
  destination = {
    zone_id         = local.zone_ids["Gateway"]
    matching_target = "ANY"
  }
}

resource "unifi_firewall_policy" "iot_gateway_block" {
  name     = "Block IoT to Gateway"
  action   = "BLOCK"
  protocol = "all"
  logging  = true

  # New connections only, so replies to connections the gateway opens still pass
  connection_state_type = "CUSTOM"
  connection_states     = ["NEW"]

  source = {
    zone_id         = local.zone_ids["IoT"]
    matching_target = "ANY"
  }
  destination = {
    zone_id         = local.zone_ids["Gateway"]
    matching_target = "ANY"
  }

  # UniFi orders policies by creation, so the block must be created after the allows it follows
  depends_on = [
    unifi_firewall_policy.iot_gateway,
    unifi_firewall_policy.iot_gateway_cameras,
    unifi_firewall_policy.iot_gateway_icmp,
  ]
}

resource "unifi_firewall_policy" "allow_icmp" {
  name       = "Allow ICMP"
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
