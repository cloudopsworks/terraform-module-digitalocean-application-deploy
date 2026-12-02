mock_provider "digitalocean" {}

variables {
  release_name = "test-site"
  settings = {
    region = "nyc3"
    bucket = "test-dedicated-site"
  }
  artifact = {
    static_dir = abspath("tests/fixtures/static")
  }
}

run "default_private_prefix_and_content_metadata" {
  command = plan
  module {
    source = "./modules/static"
  }

  assert {
    condition = (
      join(",", output.object_keys) == "test-site/assets/site.css,test-site/index.html" &&
      digitalocean_spaces_bucket_object.this["assets/site.css"].bucket == "test-dedicated-site" &&
      digitalocean_spaces_bucket_object.this["assets/site.css"].acl == "private" &&
      digitalocean_spaces_bucket_object.this["assets/site.css"].content_type == "text/css" &&
      digitalocean_spaces_bucket_object.this["assets/site.css"].cache_control == "private, max-age=300" &&
      digitalocean_spaces_bucket_object.this["index.html"].cache_control == "no-cache" &&
      digitalocean_spaces_bucket_object.this["index.html"].etag == filemd5("tests/fixtures/static/index.html") &&
      digitalocean_spaces_bucket_object.this["index.html"].metadata.sha256 == filesha256("tests/fixtures/static/index.html")
    )
    error_message = "Only private app-owned keys with accurate cache/MIME and stable byte fingerprints must be planned by default."
  }
}

run "public_access_is_explicit" {
  command = plan
  module {
    source = "./modules/static"
  }
  variables {
    settings = {
      region        = "nyc3"
      bucket        = "test-dedicated-site"
      key_prefix    = "app/test"
      public_read   = true
      cache_control = "public, max-age=3600"
      content_types = { css = "text/css; charset=utf-8" }
    }
  }

  assert {
    condition = (
      join(",", output.object_keys) == "app/test/assets/site.css,app/test/index.html" &&
      digitalocean_spaces_bucket_object.this["assets/site.css"].acl == "public-read" &&
      digitalocean_spaces_bucket_object.this["assets/site.css"].content_type == "text/css; charset=utf-8" &&
      digitalocean_spaces_bucket_object.this["assets/site.css"].cache_control == "public, max-age=3600"
    )
    error_message = "An explicit prefix and public/MIME/cache overrides must apply only to the deployment's objects."
  }
}

run "reject_unstaged_artifact" {
  command = plan
  module {
    source = "./modules/static"
  }
  variables {
    artifact = {}
  }
  expect_failures = [terraform_data.artifact]
}

run "reject_traversal_prefix" {
  command = plan
  module {
    source = "./modules/static"
  }
  variables {
    settings = {
      region     = "nyc3"
      bucket     = "test-dedicated-site"
      key_prefix = "other/../site"
    }
  }
  expect_failures = [var.settings]
}
