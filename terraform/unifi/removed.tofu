# Wi-Fi and site settings are no longer managed here. These blocks make tofu
# forget them without deleting or resetting anything on the controller.
removed {
  from = unifi_wlan.this

  lifecycle {
    destroy = false
  }
}

removed {
  from = unifi_setting.this

  lifecycle {
    destroy = false
  }
}
