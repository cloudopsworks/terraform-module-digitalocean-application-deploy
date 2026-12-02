##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

variable "release_name" {
  description = "(Required) Unique Blueprint release ID within the deployment state and target scope."
  type        = string
  nullable    = false

  validation {
    condition     = length(var.release_name) <= 63 && can(regex("^[a-z][a-z0-9]*(-[a-z0-9]+)*$", var.release_name))
    error_message = "release_name must be a lowercase name of at most 63 characters, start with a letter, and use only letters, digits or single hyphens."
  }
}

variable "artifact" {
  description = "(Optional for destroy/unlock) Normalized staged artifact supplied by Blueprint. Apply requires a staged static_dir."
  type = object({
    image        = optional(string)
    package_path = optional(string)
    static_dir   = optional(string)
    openapi_path = optional(string)
    version      = optional(string)
  })
  default  = {}
  nullable = false
}

# settings:
#   region: nyc3 # (Required) Spaces region where the existing bucket lives.
#   bucket: app-static # (Required) Existing bucket dedicated to app assets.
#   key_prefix: null # (Optional) Exclusive deployment prefix. Default: release_name.
#   public_read: false # (Optional) Whether uploaded objects are anonymous-readable. Default: false.
#   cache_control: null # (Optional) Cache-Control override for non-HTML assets. Default: private (or public if public_read), max-age=300.
#   content_types: {} # (Optional) MIME type overrides keyed by lowercase extension without the dot. Default: {}.
variable "settings" {
  description = "(Required) Existing Spaces bucket and exclusive deployment prefix; only objects in the prefix are managed."
  type = object({
    region        = string
    bucket        = string
    key_prefix    = optional(string)
    public_read   = optional(bool, false)
    cache_control = optional(string)
    content_types = optional(map(string), {})
  })
  nullable = false

  validation {
    condition = (
      can(regex("^[a-z]+[0-9]+$", var.settings.region)) &&
      try(length(var.settings.bucket) >= 3 && length(var.settings.bucket) <= 63 &&
      can(regex("^[a-z0-9]+(-[a-z0-9]+)*$", var.settings.bucket)), false) &&
      (var.settings.key_prefix == null ? true : can(regex("^[A-Za-z0-9_-]+(/[A-Za-z0-9_-]+)*$", var.settings.key_prefix)))
    )
    error_message = "Specify a Spaces region, valid bucket name and an optional nonempty relative key prefix with safe path segments."
  }
}
