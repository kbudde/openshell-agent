# Contributing

Thanks for helping improve the OpenShell agent images. This guide covers the
repository workflow; `AGENTS.md` summarizes the conventions coding agents must
follow.

## Prerequisites

- [mise](https://mise.jdx.dev) for the pinned toolchain (`mise.toml`).
- Docker with Buildx for local image builds.
- The `openshell` CLI and a reachable gateway for template and sandbox smoke
  tests.

```bash
mise run init   # install tools and git hooks
```

## Repository model

- `variants.yaml` is the single source of truth for the variant matrix. It is
  read by the scripts, mise tasks and CI.
- `layers/<name>/` holds a Dockerfile fragment and optional `files/` that the
  fragment copies into the image. Layered fragments are concatenated into a
  generated Dockerfile; they are never built on their own.
- `build/` contains the generated Dockerfiles and is gitignored. Never edit it.
- Each variant has a directory (`base/`, `generic/`, `go/`, `rust/`, `full/`)
  with `context.md` and `CHANGELOG.md`; policies live in `policies/`.

### variants.yaml schema

```yaml
registry: ghcr.io
namespace: kbudde
image: openshell-agent
base_image: nvcr.io/nvidia/base/ubuntu:24.04
variants:
  <name>:
    description: one line shown in the image catalog
    extends: <parent> # optional; inherits the parent's layer chain
    layers: [<layer>, ...] # appended after the parent chain, in order
```

## Adding a layer

1. Create `layers/<name>/Dockerfile` as a fragment:
   - No `FROM` line; the fragment is appended to the variant's stage.
   - Tools that mise provides belong in `layers/<name>/mise.toml` (see below),
     not in an `ARG` + manual download.
   - Pin remaining external versions in an `ARG` at the top with a
     `# renovate: datasource=... depName=...` comment, and reference the `ARG`
     in the `RUN` steps.
   - Declare `ARG TARGETARCH` and branch on it when a download is
     architecture-specific, so `linux/amd64` and `linux/arm64` both build.
   - Never bake credentials, tokens or private URLs into a layer.
   - End the fragment with `USER 1000:1000` (the `base` fragment additionally
     sets the command and health check).
2. For mise-provided tools, add `layers/<name>/mise.toml` and install it with:

   ```dockerfile
   COPY layers/<name>/mise.toml /tmp/mise/<name>/mise.toml
   COPY scripts/mise-install.sh /tmp/mise/mise-install.sh
   RUN bash /tmp/mise/mise-install.sh /tmp/mise/<name>
   ```

   `scripts/mise-install.sh` registers the tools in the system mise config,
   installs prebuilt binaries where available, and `mise activate` exposes
   them at runtime. Requires the `mise` layer to come first. Renovate updates
   these files.

3. Put files the fragment copies into `layers/<name>/files/`; copy them with
   `COPY --chown=1000:1000`.
4. Add the layer to the `layers:` list of every variant that should include it
   in `variants.yaml`.
5. Render and build the affected variants (see below).

## Adding a variant

1. Add an entry under `variants:` in `variants.yaml`, with `extends:` when the
   variant reuses another variant's layers.
2. Create `<variant>/context.md` (what it contains, when to use it) and
   `<variant>/CHANGELOG.md` (Keep a Changelog header plus `## [Unreleased]`).
3. Add a policy preset when the variant opens a new network surface:
   `policies/<variant>.yaml` plus the audit twin `policies/<variant>-audit.yaml`.
4. Regenerate the OpenShell templates with `mise run templates -- --apply`.
5. Seed the release tag `<variant>-v0.1.0` when the variant is first released.

## Build and test

```bash
mise run render                 # render build/Dockerfile (all variants as stages)
mise run build                  # every variant, in declaration order
VARIANT=go mise run build:image  # one variant
scripts/check-image.sh go       # metadata constraints + runtime probe
```

`scripts/check-image.sh` verifies `USER`, `VOLUME`, `WORKDIR` and the standard
labels, then runs a probe inside the image (agent binary, config, login shell
and the variant's toolchains).

Smoke test in a real sandbox:

```bash
openshell sandbox create --from openshell-agent:<variant> --name test-<variant>
openshell forward start 44444 test-<variant>
curl -fsS http://127.0.0.1:44444/global/health
openshell sandbox delete test-<variant>
```

## Lint, format and security

```bash
mise run lint       # hadolint, yamllint, shellcheck, actionlint, markdownlint
mise run fmt-check  # shfmt + prettier, no writes
mise run format     # write formatting fixes
mise run security   # trivy fs, gitleaks, zizmor
mise run check      # lint + fmt-check + security
```

CI runs the same commands in `.github/workflows/lint.yml` and
`.github/workflows/security.yml`.

## Commit conventions

Use [Conventional Commits](https://www.conventionalcommits.org/). The scope is
the variant name when the change targets one variant, for example:

```text
feat(go): add golangci-lint to the Go layer
fix(rust): put the cargo registry cache under /sandbox/.cache
docs(readme): document the Serena dashboard port
chore(ci): pin trivy-action
```

Shared changes use a component scope (`ci`, `scripts`, `docs`, `deps`). Pull
request titles follow the same convention. Mark breaking changes with `!`
(`feat(generic)!: ...`) and explain the migration in the body.

## Release flow

- Each variant is versioned independently with semver; there is no shared
  repository version.
- Release tags are `<variant>-v<semver>` (for example `go-v0.2.0`).
  `scripts/version.sh <variant>` prints the highest released version.
- `CHANGELOG.md` per variant is generated by git-cliff from the conventional
  commits that touch that variant.
- CI publishes `<variant>` and `<variant>-v<semver>` only when the version tag
  is part of the build. Without a bump, images are built but not published.
- There is no `latest` tag; use `<variant>` for the newest release of a
  variant.

Prepare a release with:

```bash
git fetch --tags
mise run release -- --dry-run   # changed variants and their next versions
mise run release               # changelog commit and annotated tag per variant
git push --follow-tags          # publish the commits and tags
```

`mise run release` only releases variants that changed since their last tag
(layer-aware, via `scripts/discover-images.sh`) and computes the next version
with git-cliff. It regenerates `<variant>/CHANGELOG.md`, commits it as
`chore(<variant>): release <variant>-v<semver>` and creates the annotated tag.
The working tree must be clean. Options:

- `mise run release -- go` or `VARIANT=go mise run release` releases one variant.
- `--dry-run` prints the plan without changing anything.
- `--push` runs `git push --follow-tags` at the end.
- `--no-fetch` skips the `git fetch --tags origin` the script does by default.

`--follow-tags` pushes annotated tags reachable from the pushed branch. To push
a single release explicitly, use `git push origin go-v0.2.0`.

## Dependency updates

Pinned versions are managed by [Renovate](https://docs.renovatebot.com/) in
`renovate.json5`:

- layer `ARG` versions, annotated with a `# renovate:` comment in the
  Dockerfiles,
- the base image in `variants.yaml`,
- GitHub Actions (pinned to commit SHAs),
- `mise.toml` tools.

Run Renovate locally and apply its updates:

```bash
mise run renovate              # apply minor/patch/pin/digest updates
mise run renovate -- --dry-run  # only list the proposed updates
mise run renovate -- --all      # include major updates
```

The task runs Renovate in Docker (`RENOVATE_IMAGE`, default
`ghcr.io/renovatebot/renovate:latest`) and needs a GitHub token for lookups
(`GITHUB_COM_TOKEN`, `RENOVATE_TOKEN`, `GH_TOKEN`, or `gh auth token`). The full
Renovate log is written to `.renovate-run.log`.
