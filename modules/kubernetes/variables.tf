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
    condition     = length(var.release_name) <= 53 && can(regex("^[a-z][a-z0-9]*(-[a-z0-9]+)*$", var.release_name))
    error_message = "release_name must be a lowercase name of at most 53 characters, start with a letter, and use only letters, digits or single hyphens."
  }
}

variable "artifact" {
  description = "(Optional for destroy/unlock) Normalized staged artifact supplied by Blueprint. Apply requires an OCI image by digest."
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
#   cluster_name: app-dev # (Required) Cluster name for identification; providers are configured by the caller.
#   namespace: app-dev # (Required) Kubernetes namespace to deploy in.
#   create_namespace: false # (Optional) Own the namespace and its teardown. Default: false.
#   chart: /staging/helm/charts # (Required) Absolute bundled chart path or remote chart name.
#   chart_version: null # (Optional) Required for a remote chart, omitted for a bundled chart.
#   chart_repository: null # (Optional) HTTPS or OCI repository URL. Default: local chart.
#   values_files: [] # (Optional) Absolute paths to staged Helm values files. Default: [].
#   values: [] # (Optional) Inline Helm values documents, overlaid after files. Default: [].
#   wait_timeout: 600 # (Optional) Helm wait timeout in seconds. Default: 600.
variable "settings" {
  description = "(Required) Chart/values and ownership settings for a workload on an existing DOKS cluster."
  type = object({
    cluster_name     = string
    namespace        = string
    create_namespace = optional(bool, false)
    chart            = string
    chart_version    = optional(string)
    chart_repository = optional(string)
    values_files     = optional(list(string), [])
    values           = optional(list(string), [])
    wait_timeout     = optional(number, 600)
  })
  nullable = false

  validation {
    condition = (
      try(length(trimspace(var.settings.cluster_name)) > 0 && length(var.settings.namespace) <= 63 &&
      can(regex("^[a-z0-9]+(-[a-z0-9]+)*$", var.settings.namespace)), false) &&
      (!var.settings.create_namespace || !contains(["default", "kube-system", "kube-public", "kube-node-lease"], coalesce(var.settings.namespace, "~"))) &&
      var.settings.wait_timeout >= 1 && floor(var.settings.wait_timeout) == var.settings.wait_timeout
    )
    error_message = "Set the cluster name and a valid namespace; create_namespace cannot own built-in namespaces. wait_timeout must be a positive integer."
  }

  validation {
    condition = (
      var.settings.chart_repository == null ?
      try(startswith(var.settings.chart, "/"), false) :
      can(regex("^(https|oci)://[^[:space:]]+$", var.settings.chart_repository)) &&
      can(regex("^[0-9]+[.][0-9]+[.][0-9]+([-+][A-Za-z0-9.+-]+)?$", var.settings.chart_version))
    )
    error_message = "Use an absolute bundled chart path or configure a remote HTTPS/OCI chart repository with an exact chart version."
  }
}
