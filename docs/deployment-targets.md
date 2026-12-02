# DigitalOcean deployment targets

Select one submodule in Blueprint. The repository root owns no infrastructure.

| Submodule | Artifact | What application state owns |
| --- | --- | --- |
| `modules/kubernetes` | OCI image by digest | Helm release and, only on opt-in, its dedicated namespace |
| `modules/appplatform` | OCI image by digest | App Platform app with one service or worker |
| `modules/static` | Prebuilt directory with `index.html` | Individual Spaces objects under one exclusive prefix |

**Unsupported:** DigitalOcean Functions, API Gateway policies, and device testing. These are not aliases for an App Platform worker or any other target.

## Kubernetes (DOKS)

Set `settings.cluster_name` and `settings.namespace` for an existing cluster. The caller configures Helm and Kubernetes providers and ensures registry pull access in the namespace. Set `settings.chart` to an absolute staged directory or to a named chart with `settings.chart_repository` (HTTPS or OCI) and exact `settings.chart_version`. Optional `settings.values_files` takes absolute staged values paths; optional `settings.values` takes inline YAML strings.

The module writes `artifact.image` as `image.repository` and `image.digest` in the final Helm values layer. Use a chart that renders both. Enable `settings.create_namespace` only for a dedicated namespace: deletion removes all resources in it.

## App Platform

Set `settings.region` to an App Platform region such as `nyc` and `settings.instance_size_slug` to an available instance plan. The default `settings.component_type` is `service`; use `worker` for non-HTTP processing without service routing or a health endpoint. Configure runtime values in `settings.environment` only if they are nonsecret. Use `DIGITALOCEAN_TOKEN` or caller-injected credentials.

The supported image forms are `registry.digitalocean.com/<registry>/<repository>@sha256:…`, `ghcr.io/<owner>/<repository>@sha256:…`, and `docker.io/<owner>/<repository>@sha256:…`. Blueprint publishes to DOCR; the artifact must be in the registry connected to App Platform in the target account. Public external registries can be used by callers that supply their own prebuilt artifact; private external-registry credentials, mutable tags, and source builds are not wired. See the [App Platform container guide](https://docs.digitalocean.com/products/app-platform/how-to/deploy-from-container-images/) and [Terraform app resource](https://docs.digitalocean.com/reference/terraform/reference/resources/app/).

## Static site on Spaces

Set `settings.region` (for example `nyc3`) and `settings.bucket` to an existing dedicated bucket. The `settings.key_prefix` defaults to the release name. Overlapping Terraform states can overwrite/delete the same keys. `settings.public_read` is opt-in and applies only to these objects. Bucket policies, CDN, DNS, redirects, and SPA routing remain external.

Supply an absolute staged `artifact.static_dir` containing `index.html`. Blueprint validates extraction paths and symlinks, and verifies the same bytes are available for saved-plan apply. ETags track content changes and SHA-256 is recorded in metadata. Deleting an owned key also deletes its versions for versioned buckets, but not the bucket or siblings. Supply `SPACES_ACCESS_KEY_ID` and `SPACES_SECRET_ACCESS_KEY` securely and use separate credentials for state. See the [Terraform Spaces object resource](https://docs.digitalocean.com/reference/terraform/reference/resources/spaces_bucket_object/).

## Local verification

```sh
tofu init -backend=false -test-directory=tests
tofu validate
tofu test
```

Use equivalent `terraform` commands in a separate working directory. Tests plan against pinned provider schemas with mocks and do not provision infrastructure.
