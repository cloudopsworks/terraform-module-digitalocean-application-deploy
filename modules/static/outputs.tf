##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

output "object_keys" {
  description = "Only the deployment-owned object keys in the existing Spaces bucket."
  value       = sort([for object in digitalocean_spaces_bucket_object.this : object.key])
}
