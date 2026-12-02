##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

output "app_id" {
  description = "DigitalOcean App Platform application ID."
  value       = digitalocean_app.this.id
}

output "live_url" {
  description = "Live App Platform URL reported by the provider; workers have no public interface."
  value       = var.settings.component_type == "service" ? digitalocean_app.this.live_url : null
}
