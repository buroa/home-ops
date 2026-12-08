locals {
  # time.cloudflare.com, handed to every DHCP client
  ntp_servers = ["162.159.200.1", "162.159.200.123"]

  networks = {
    local = {
      subnet = "192.168.0.1/24"
      dhcp   = { start = "192.168.0.100", stop = "192.168.0.199" }
    }
    trusted = {
      vlan   = 2
      subnet = "192.168.1.1/24"
      mdns   = true
      dhcp   = { start = "192.168.1.100", stop = "192.168.1.199", leasetime = "24h0m0s" }
    }
    servers = {
      vlan   = 10
      subnet = "192.168.10.1/24"
      # Nodes PXE boot from tank
      dhcp = {
        start = "192.168.10.100"
        stop  = "192.168.10.199"
        boot = {
          server   = cidrhost("192.168.10.1/24", local.clients.servers.tank.host)
          filename = "snp.efi"
        }
      }
    }
    # Cilium LoadBalancer addresses, announced over BGP, so no DHCP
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

  # The firewall zones do the isolating
  network_isolation = false

  # Only the gateway may answer DHCP on a network
  dhcp_guarding = !can(each.value.dhcp) ? null : {
    enabled = true
    servers = [cidrhost(each.value.subnet, 1)]
  }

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
    ntp = {
      enabled = true
      servers = local.ntp_servers
    }
  }
}
