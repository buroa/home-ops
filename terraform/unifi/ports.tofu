locals {
  port_forwards = {
    "Xbox"        = { ip = unifi_client.this["xbox"].fixed_ip, port = "3074", protocol = "tcp_udp" }
    "qBittorrent" = { ip = local.services.qbittorrent, port = "50413", protocol = "tcp" }
  }
}

resource "unifi_port_forward" "this" {
  for_each = local.port_forwards

  name     = each.key
  protocol = each.value.protocol

  wan = {
    interface = "wan"
    port      = each.value.port
  }
  forward = {
    ip   = each.value.ip
    port = each.value.port
  }
}
