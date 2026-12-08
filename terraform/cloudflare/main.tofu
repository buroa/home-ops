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

provider "cloudflare" {
  api_token = data.onepassword_item.cloudflare.section_map[""].field_map["CLOUDFLARE_API_TOKEN"].value
}

locals {
  zone_id = nonsensitive(data.onepassword_item.cloudflare.section_map[""].field_map["CLOUDFLARE_ZONE_ID"].value)
}
