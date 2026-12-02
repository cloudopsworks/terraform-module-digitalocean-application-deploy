mock_provider "digitalocean" {}

variables {
  release_name = "test-app"
  settings = {
    region             = "nyc"
    instance_size_slug = "apps-s-1vcpu-1gb"
    health_check_path  = "/healthz"
    http_port          = 3000
    environment        = { LOG_LEVEL = "info" }
  }
  artifact = {
    image = "registry.digitalocean.com/test-registry/test-app@sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
  }
}

run "service_uses_prebuilt_docr_digest" {
  command = plan
  module {
    source = "./modules/appplatform"
  }

  assert {
    condition = (
      digitalocean_app.this.spec[0].service[0].image[0].registry_type == "DOCR" &&
      digitalocean_app.this.spec[0].service[0].image[0].repository == "test-app" &&
      digitalocean_app.this.spec[0].service[0].image[0].digest == split("@", var.artifact.image)[1] &&
      length(digitalocean_app.this.spec[0].service[0].github) == 0 &&
      length(digitalocean_app.this.spec[0].service[0].git) == 0
    )
    error_message = "A DOCR artifact must plan a digest-based image deployment without a source build."
  }

  assert {
    condition = (
      digitalocean_app.this.spec[0].service[0].http_port == 3000 &&
      digitalocean_app.this.spec[0].service[0].health_check[0].http_path == "/healthz" &&
      one(digitalocean_app.this.spec[0].service[0].env).key == "LOG_LEVEL"
    )
    error_message = "Service settings and the runtime environment must be preserved."
  }
}

run "worker_has_no_service" {
  command = plan
  module {
    source = "./modules/appplatform"
  }
  variables {
    settings = {
      region             = "nyc"
      instance_size_slug = "apps-s-1vcpu-1gb"
      component_type     = "worker"
      instance_count     = 2
    }
    artifact = {
      image = "ghcr.io/test-owner/test-app@sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
    }
  }

  assert {
    condition = (
      length(digitalocean_app.this.spec[0].service) == 0 &&
      digitalocean_app.this.spec[0].worker[0].instance_count == 2 &&
      digitalocean_app.this.spec[0].worker[0].image[0].registry_type == "GHCR" &&
      digitalocean_app.this.spec[0].worker[0].image[0].registry == "test-owner" &&
      digitalocean_app.this.spec[0].worker[0].image[0].digest == split("@", var.artifact.image)[1]
    )
    error_message = "A worker must not create a service and must run the supplied digest."
  }
}

run "reject_mutable_image" {
  command = plan
  module {
    source = "./modules/appplatform"
  }
  variables {
    artifact = { image = "registry.digitalocean.com/test-registry/test-app:latest" }
  }
  expect_failures = [digitalocean_app.this]
}

run "reject_functions" {
  command = plan
  module {
    source = "./modules/appplatform"
  }
  variables {
    settings = {
      region             = "nyc"
      instance_size_slug = "apps-s-1vcpu-1gb"
      component_type     = "function"
    }
  }
  expect_failures = [var.settings]
}
