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
    {
      ref         = "id_sign_in"
      description = "id.k13.dev: limit passkey and one-time access sign-in attempts"
      action      = "block"

      expression = trimspace(<<-EOT
        http.host eq "id.k13.dev"
        and http.request.method eq "POST"
        and (
          http.request.uri.path eq "/api/webauthn/login/finish"
          or starts_with(http.request.uri.path, "/api/one-time-access-token/")
        )
      EOT
      )

      ratelimit = {
        characteristics     = ["cf.colo.id", "ip.src"]
        period              = 60
        requests_per_period = 10
        mitigation_timeout  = 600
      }
    },
    {
      ref         = "auth_failures"
      description = "Block clients that get 40 responses of 401 or 403 in a minute"
      action      = "block"
      expression  = "true"

      ratelimit = {
        characteristics     = ["cf.colo.id", "ip.src"]
        counting_expression = "http.response.code in {401 403}"
        period              = 60
        requests_per_period = 40
        mitigation_timeout  = 600
      }
    },
  ]
}
