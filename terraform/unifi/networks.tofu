locals {
  ntp_servers = ["162.159.200.1", "162.159.200.123"]

  networks = {
    local = {
      subnet        = "192.168.0.1/24"
      dhcp          = { start = "192.168.0.100", stop = "192.168.0.199" }
      dhcp_guarding = { enabled = true, servers = ["192.168.0.1"] }
    }
    trusted = {
      vlan   = 2
      subnet = "192.168.1.1/24"
      mdns   = true
      dhcp   = { start = "192.168.1.100", stop = "192.168.1.199", leasetime = "24h0m0s", ntp = local.ntp_servers }
    }
    servers = {
      vlan   = 10
      subnet = "192.168.10.1/24"
      # Nodes PXE boot from tank
      dhcp = { start = "192.168.10.100", stop = "192.168.10.199", ntp = local.ntp_servers, boot = { server = cidrhost("192.168.10.1/24", local.clients.servers.tank.host), filename = "snp.efi" } }
    }
    # Cilium LoadBalancer addresses, announced over L2, so no DHCP
    services = {
      vlan        = 20
      subnet      = "192.168.20.1/24"
      domain_name = "internal"
    }
    iot = {
      vlan   = 30
      subnet = "192.168.30.1/24"
      mdns   = true
      dhcp   = { start = "192.168.30.100", stop = "192.168.30.199" }
    }
    guest = {
      vlan    = 40
      subnet  = "192.168.40.1/24"
      purpose = "guest"
      dhcp    = { start = "192.168.40.100", stop = "192.168.40.199", leasetime = "4h0m0s" }
    }
  }
}

resource "unifi_network" "this" {
  for_each = local.networks

  name          = upper(each.key)
  purpose       = try(each.value.purpose, "corporate")
  vlan          = try(each.value.vlan, null)
  subnet        = each.value.subnet
  domain_name   = try(each.value.domain_name, null)
  multicast_dns = try(each.value.mdns, false)

  dhcp_guarding = try(each.value.dhcp_guarding, null)

  dhcp_server = !can(each.value.dhcp) ? null : {
    enabled     = true
    start       = each.value.dhcp.start
    stop        = each.value.dhcp.stop
    leasetime   = try(each.value.dhcp.leasetime, "168h0m0s")
    tftp_server = try(each.value.dhcp.boot.server, null)
    boot = !can(each.value.dhcp.boot) ? null : {
      enabled  = true
      server   = each.value.dhcp.boot.server
      filename = each.value.dhcp.boot.filename
    }
    ntp = !can(each.value.dhcp.ntp) ? null : {
      enabled = true
      servers = each.value.dhcp.ntp
    }
  }
}
