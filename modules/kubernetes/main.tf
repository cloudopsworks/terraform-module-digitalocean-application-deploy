##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

locals {
  image     = try(regex("^(?P<repository>[a-z0-9][a-z0-9.:-]*/[a-z0-9][a-z0-9._/-]*)@(?P<digest>sha256:[a-f0-9]{64})$", var.artifact.image), null)
  namespace = var.settings.create_namespace ? kubernetes_namespace_v1.this[0].metadata[0].name : var.settings.namespace
}

resource "kubernetes_namespace_v1" "this" {
  count = var.settings.create_namespace ? 1 : 0

  metadata {
    name = var.settings.namespace
  }
}

resource "helm_release" "this" {
  name       = var.release_name
  namespace  = local.namespace
  chart      = var.settings.chart
  repository = var.settings.chart_repository
  version    = var.settings.chart_version

  atomic          = true
  cleanup_on_fail = true
  timeout         = var.settings.wait_timeout
  wait_for_jobs   = true

  values = concat(
    [for p in var.settings.values_files : try(file(p), "")],
    var.settings.values,
    local.image == null ? [] : [yamlencode({ image = local.image })],
  )

  lifecycle {
    precondition {
      condition     = local.image != null
      error_message = "artifact.image must be a fully-qualified OCI image reference by sha256 digest, not a tag."
    }
    precondition {
      condition     = alltrue([for p in var.settings.values_files : try(startswith(p, "/") && can(file(p)), false)])
      error_message = "Each settings.values_files entry must be an absolute path to an available staged Helm values file."
    }
  }
}
