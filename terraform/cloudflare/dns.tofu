locals {
  dmarc_rua = "5494ea636d924ebc8d1639a951230b7c@dmarc-reports.cloudflare.net"

  dns_records = {
    smtp2go_return = {
      type    = "CNAME"
      name    = "em889978.k13.dev"
      content = "return.smtp2go.net"
    }
    smtp2go_dkim = {
      type    = "CNAME"
      name    = "s889978._domainkey.k13.dev"
      content = "dkim.smtp2go.net"
    }
    spf = {
      type    = "TXT"
      name    = "k13.dev"
      content = "\"v=spf1 include:smtp2go.net include:skre.me ~all\""
    }
    dmarc = {
      type    = "TXT"
      name    = "_dmarc.k13.dev"
      content = "\"v=DMARC1; p= reject; rua=mailto:${local.dmarc_rua}\""
    }
    caa_iodef = {
      type = "CAA"
      name = "k13.dev"
      data = {
        flags = 0
        tag   = "iodef"
        value = "mailto:skre@skre.me"
      }
    }
  }
}

resource "cloudflare_dns_record" "this" {
  for_each = local.dns_records

  zone_id = local.zone_id
  type    = each.value.type
  name    = each.value.name
  content = try(each.value.content, null)
  data    = try(each.value.data, null)
  ttl     = 1
}

import {
  to = cloudflare_dns_record.this["caa_iodef"]
  id = "${local.zone_id}/041927e5ac0e73d538c29d07eda8e09f"
}
