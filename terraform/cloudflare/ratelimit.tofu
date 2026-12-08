resource "cloudflare_ruleset" "ratelimit" {
  zone_id = local.zone_id
  name    = "default"
  kind    = "zone"
  phase   = "http_ratelimit"

  rules = [
    {
      ref         = "silo_login"
      description = "silo.k13.dev: limit login attempts"
      action      = "block"

      expression = trimspace(<<-EOT
        http.host eq "silo.k13.dev"
        and http.request.method eq "POST"
        and http.request.uri.path eq "/api/v2/auth/login"
      EOT
      )

      ratelimit = {
        characteristics     = ["cf.colo.id", "ip.src"]
        period              = 60
        requests_per_period = 10
        mitigation_timeout  = 600
      }
    },
  ]
}
