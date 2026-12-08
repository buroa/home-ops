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
  }
}

resource "cloudflare_dns_record" "this" {
  for_each = local.dns_records

  zone_id = local.zone_id
  type    = each.value.type
  name    = each.value.name
  content = each.value.content
  ttl     = 1
}

import {
  for_each = {
    smtp2go_return = "19e673adde903c4d2a813a2e90f49efb"
    smtp2go_dkim   = "01265344e8c5ff5bccbad0cb4e6da3a6"
    spf            = "fe06354fc95eb343d03353bb871a5638"
    dmarc          = "3ca3d097daa23930031ce852e449cf93"
  }
  to = cloudflare_dns_record.this[each.key]
  id = "${local.zone_id}/${each.value}"
}
