terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "5.30.0"
    }
    onepassword = {
      source  = "1Password/onepassword"
      version = "3.5.0"
    }
  }
}

data "onepassword_vault" "kubernetes" {
  name = "Kubernetes"
}

data "onepassword_item" "cloudflare" {
  vault = data.onepassword_vault.kubernetes.uuid
  title = "cloudflare"
}

locals {
  secrets = data.onepassword_item.cloudflare.section_map[""].field_map
  zone_id = nonsensitive(local.secrets["CLOUDFLARE_ZONE_ID"].value)
}

provider "cloudflare" {
  api_token = local.secrets["CLOUDFLARE_API_TOKEN"].value
}
