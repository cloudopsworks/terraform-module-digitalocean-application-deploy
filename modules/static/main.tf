##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

locals {
  prefix = coalesce(var.settings.key_prefix, var.release_name)

  # A missing directory during destroy must not cause file reads. A normal plan
  # with missing or invalid content fails the separate artifact precondition.
  staged = var.artifact.static_dir != null && try(startswith(var.artifact.static_dir, "/"), false)
  files  = local.staged ? try(fileset(var.artifact.static_dir, "**"), toset([])) : toset([])
  valid_files = toset([
    for path in local.files : path if can(regex("^([A-Za-z0-9_-][A-Za-z0-9_.-]*/)*[A-Za-z0-9_-][A-Za-z0-9_.-]*$", path))
  ])
  extensions = {
    for path in local.valid_files : path => lower(try(regex("[.]([^./]+)$", path)[0], ""))
  }
  content_types = merge({
    css   = "text/css"
    gif   = "image/gif"
    html  = "text/html"
    ico   = "image/x-icon"
    jpeg  = "image/jpeg"
    jpg   = "image/jpeg"
    js    = "text/javascript"
    json  = "application/json"
    mjs   = "text/javascript"
    png   = "image/png"
    svg   = "image/svg+xml"
    txt   = "text/plain"
    wasm  = "application/wasm"
    webp  = "image/webp"
    woff  = "font/woff"
    woff2 = "font/woff2"
    xml   = "application/xml"
  }, var.settings.content_types)
  asset_cache_control = coalesce(var.settings.cache_control, var.settings.public_read ? "public, max-age=300" : "private, max-age=300")
}

resource "terraform_data" "artifact" {
  lifecycle {
    precondition {
      condition     = contains(local.files, "index.html") && local.valid_files == local.files
      error_message = "Provide an absolute staged static_dir containing index.html and safe artifact paths; dotfiles, spaces, backslashes and nonportable path segments are unsupported."
    }
  }
}

resource "digitalocean_spaces_bucket_object" "this" {
  for_each = local.valid_files

  region        = var.settings.region
  bucket        = var.settings.bucket
  key           = "${local.prefix}/${each.key}"
  source        = "${var.artifact.static_dir}/${each.key}"
  etag          = filemd5("${var.artifact.static_dir}/${each.key}")
  acl           = var.settings.public_read ? "public-read" : "private"
  cache_control = local.extensions[each.key] == "html" ? "no-cache" : local.asset_cache_control
  content_type  = lookup(local.content_types, local.extensions[each.key], "application/octet-stream")
  metadata      = { sha256 = filesha256("${var.artifact.static_dir}/${each.key}") }

  depends_on = [terraform_data.artifact]
}
