terraform {
  required_providers {
    onepassword = {
      source  = "1Password/onepassword"
      version = "3.5.0"
    }
    unifi = {
      source  = "ubiquiti-community/unifi"
      version = "0.70.1"
    }
  }
}

data "onepassword_vault" "kubernetes" {
  name = "Kubernetes"
}

data "onepassword_item" "unifi" {
  vault = data.onepassword_vault.kubernetes.uuid
  title = "unifi"
}

provider "unifi" {
  api_url = "https://unifi.internal"
  api_key = data.onepassword_item.unifi.section_map[""].field_map["UNIFI_API_KEY"].value

  # The controller serves a self-signed certificate
  allow_insecure = true
}
