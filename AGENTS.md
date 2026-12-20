# AGENTS.md

Guidance for coding agents working in this repository. Read it together with
`feature.md` (the living requirements document) and `variants.yaml` (the
variant matrix).

## What this repository is

It builds OCI workload images for OpenShell sandboxes that run an OpenCode
agent. Every variant is a tag of one image repository,
`ghcr.io/kbudde/openshell-agent`. Variants are composed from layer fragments
that are rendered into a Dockerfile per variant.

## Layout

```text
variants.yaml            variant matrix: registry, image, base image, variants
feature.md               decisions and open requirements; update it when scope changes
layers/<name>/           Dockerfile fragment, mise.toml tools + files/ copied into the image
scripts/                 lib, render, build, discover, check-image, templates, version
base/ ... full/          per-variant context.md and CHANGELOG.md
profiles/                OpenShell provider profiles (YAML)
policies/                complete policy per variant, plus <variant>-audit.yaml
build/                   generated Dockerfiles, gitignored
.github/workflows/       lint, security and build pipelines
```

## Conventions

- Layer fragments (`layers/<name>/Dockerfile`) never contain `FROM`. They are
  appended to a generated Dockerfile by `scripts/render-dockerfiles.sh`.
- Every fragment ends with `USER 1000:1000`. Switch to `USER root` inside the
  fragment when a step needs root, and switch back before the end. The `base`
  fragment additionally declares the command and health check.
- Pin external versions in `ARG` declarations at the top of the fragment; do
  not hardcode versions inside `RUN`.
- Declare `ARG TARGETARCH` and handle architecture-specific downloads so both
  `linux/amd64` and `linux/arm64` build.
- The image contract is `USER 1000:1000`, no `VOLUME`, and `WORKDIR` unset or
  `/sandbox`. `HOME` and the workspace are `/sandbox`.
- Never bake credentials or tokens into an image. Providers inject them at
  runtime.
- The only ports are the OpenCode server on `44444` and the Serena dashboard on
  `127.0.0.1:24282`. Do not invent others.
- Variant names (`base`, `generic`, `go`, `rust`, `full`) are also commit
  scopes and tag prefixes (`<variant>-v<semver>`).
- Do not edit `build/`; regenerate it with `mise run render`.

## Commands

```bash
mise run init        # install tools and git hooks
mise run render      # render Dockerfiles into build/
mise run build       # build every variant locally
VARIANT=go mise run build:image
scripts/check-image.sh go
mise run lint
mise run fmt-check
mise run security
mise run check       # lint + fmt-check + security
mise run release     # changelog commits and tags for changed variants
mise run renovate    # apply Renovate dependency updates locally
mise run templates   # print OpenShell template commands (--apply to run them)
```

## Before finishing a change

- Render the affected variants and build at least those images.
- Run `scripts/check-image.sh <variant>` on every built variant.
- Run `mise run check` (or `lint`, `fmt-check`, `security` separately).
- Update the affected `<variant>/CHANGELOG.md` [Unreleased] section and
  `context.md` when the variant contents change.
- Update `feature.md` when a decision or requirement changes.
