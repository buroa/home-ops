resource "cloudflare_ruleset" "compression" {
  zone_id = local.zone_id
  name    = "default"
  kind    = "zone"
  phase   = "http_response_compression"

  rules = [
    {
      ref         = "zstd"
      description = "Prefer zstd, then brotli, then gzip"
      expression  = "true"
      action      = "compress_response"
      action_parameters = {
        algorithms = [
          { name = "zstd" },
          { name = "brotli" },
          { name = "gzip" },
        ]
      }
    },
  ]
}
