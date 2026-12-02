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
    condition     = length(var.release_name) <= 32 && can(regex("^[a-z][a-z0-9]*(-[a-z0-9]+)*$", var.release_name))
    error_message = "release_name must be a lowercase name of at most 32 characters, start with a letter, and use only letters, digits or single hyphens."
  }
}

variable "artifact" {
  description = "(Optional for destroy/unlock) Normalized staged artifact supplied by Blueprint. Apply requires a supported OCI image by digest."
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
#   region: nyc # (Required) App Platform region, not a Spaces/DOKS datacenter slug.
#   project_id: null # (Optional) Existing DigitalOcean project UUID. Default: account default project.
#   component_type: service # (Optional) service or worker. Default: service.
#   instance_size_slug: apps-s-1vcpu-1gb # (Required) Available App Platform instance plan.
#   instance_count: 1 # (Optional) Positive fixed scale. Default: 1.
#   http_port: 8080 # (Optional) Service listener only. Default: 8080.
#   health_check_path: /healthz # (Optional) HTTP check for a service. Default: omitted (platform default).
#   run_command: null # (Optional) Component command override. Default: image entry point.
#   environment: {} # (Optional) Nonsecret runtime values only. Default: {}.
variable "settings" {
  description = "(Required) Desired App Platform service or worker configuration."
  type = object({
    region             = string
    project_id         = optional(string)
    component_type     = optional(string, "service")
    instance_size_slug = string
    instance_count     = optional(number, 1)
    http_port          = optional(number, 8080)
    health_check_path  = optional(string)
    run_command        = optional(string)
    environment        = optional(map(string), {})
  })
  nullable = false

  validation {
    condition     = contains(["service", "worker"], var.settings.component_type)
    error_message = "DigitalOcean App Platform only supports Blueprint component types service and worker; Functions and other component types are not supported."
  }

  validation {
    condition = (
      try(length(trimspace(var.settings.region)) > 0 && length(trimspace(var.settings.instance_size_slug)) > 0, false) &&
      var.settings.instance_count >= 1 && floor(var.settings.instance_count) == var.settings.instance_count &&
      var.settings.http_port >= 1 && var.settings.http_port <= 65535 && floor(var.settings.http_port) == var.settings.http_port &&
      (var.settings.health_check_path == null ? true : var.settings.component_type == "service" && startswith(var.settings.health_check_path, "/"))
    )
    error_message = "Set a region, instance plan and positive integer count; use a valid HTTP port and only use a health check path starting with / on a service."
  }
}
