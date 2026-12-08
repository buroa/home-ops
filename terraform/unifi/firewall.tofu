locals {
  # Rollout switch. While false, the zones and policies exist but every network stays in
  # Internal, so nothing is filtered. Set it to true to move the networks into their zones.
  segmented = false

  zones = {
    Management = ["local"]
    Trusted    = ["trusted"]
    Servers    = ["servers", "services"]
    IoT        = ["iot"]
  }

  # UniFi's defaults for a custom zone: it may reach External and Gateway, the gateway may
  # reach it, and everything else is blocked, including traffic inside the zone.

  # Source zone => zones it may open connections to. Replies are always allowed back.
  allow = {
    Management = ["Trusted", "Servers", "IoT"]
    Trusted    = ["Management", "Servers", "IoT"]
    # Servers to Servers covers traffic routed between SERVERS and SERVICES
    Servers = ["Servers", "IoT"]
    Vpn     = ["Management", "Trusted", "Servers", "IoT"]
  }

  # Already blocked by default. Declared so that matches are logged.
  block = {
    Servers = ["Management", "Trusted"]
    IoT     = ["Management", "Trusted", "Servers"]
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
  for_each = merge(
    { for name, networks in local.zones : name => local.segmented ? networks : [] },
    {
      Internal = local.segmented ? [] : flatten(values(local.zones))
      Hotspot  = ["guest"]
    },
  )

  name        = each.key
  network_ids = sort([for network in each.value : unifi_network.this[network].id])
}

data "unifi_firewall_zone" "builtin" {
  for_each = toset(["External", "Gateway", "Vpn"])

  name = each.key
}

resource "unifi_firewall_policy" "allow" {
  for_each = merge([
    for source, destinations in local.allow : {
      for destination in destinations : "${source} to ${destination}" => { source = source, destination = destination }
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

resource "unifi_firewall_policy" "block" {
  for_each = merge([
    for source, destinations in local.block : {
      for destination in destinations : "${source} to ${destination}" => { source = source, destination = destination }
    }
  ]...)

  name     = "Block ${each.key}"
  action   = "BLOCK"
  protocol = "all"
  logging  = true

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
    client_macs     = [for camera in ["entry-camera", "server-camera"] : local.clients.iot[camera].mac]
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
