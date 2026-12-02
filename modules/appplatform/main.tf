##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

locals {
  image_parts = try(regex("^(?P<host>registry[.]digitalocean[.]com|ghcr[.]io|docker[.]io)/(?P<owner>[a-z0-9][a-z0-9._-]*)/(?P<repository>[a-z0-9][a-z0-9._-]*)@(?P<digest>sha256:[a-f0-9]{64})$", var.artifact.image), null)
  registry_type = {
    "registry.digitalocean.com" = "DOCR"
    "ghcr.io"                   = "GHCR"
    "docker.io"                 = "DOCKER_HUB"
  }
  image = {
    registry_type = try(local.registry_type[local.image_parts.host], null)
    registry      = try(local.image_parts.host == "registry.digitalocean.com" ? null : local.image_parts.owner, null)
    repository    = try(local.image_parts.repository, null)
    digest        = try(local.image_parts.digest, null)
  }
}

resource "digitalocean_app" "this" {
  project_id = var.settings.project_id

  spec {
    name   = var.release_name
    region = var.settings.region

    dynamic "service" {
      for_each = var.settings.component_type == "service" ? [var.settings] : []
      content {
        name               = "app"
        instance_size_slug = service.value.instance_size_slug
        instance_count     = service.value.instance_count
        http_port          = service.value.http_port
        run_command        = service.value.run_command

        image {
          registry_type = local.image.registry_type
          registry      = local.image.registry
          repository    = local.image.repository
          digest        = local.image.digest
        }

        dynamic "health_check" {
          for_each = service.value.health_check_path == null ? [] : [service.value.health_check_path]
          content {
            http_path = health_check.value
          }
        }

        dynamic "env" {
          for_each = service.value.environment
          content {
            key   = env.key
            value = env.value
            scope = "RUN_TIME"
            type  = "GENERAL"
          }
        }
      }
    }

    dynamic "worker" {
      for_each = var.settings.component_type == "worker" ? [var.settings] : []
      content {
        name               = "app"
        instance_size_slug = worker.value.instance_size_slug
        instance_count     = worker.value.instance_count
        run_command        = worker.value.run_command

        image {
          registry_type = local.image.registry_type
          registry      = local.image.registry
          repository    = local.image.repository
          digest        = local.image.digest
        }

        dynamic "env" {
          for_each = worker.value.environment
          content {
            key   = env.key
            value = env.value
            scope = "RUN_TIME"
            type  = "GENERAL"
          }
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = local.image_parts != null
      error_message = "Provide artifact.image as an immutable registry.digitalocean.com, ghcr.io, or docker.io owner/repository@sha256 digest; mutable tags or source builds are not supported."
    }
  }
}
