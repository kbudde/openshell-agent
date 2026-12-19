# openshell-agent images

OCI workload images for OpenShell sandboxes running an OpenCode agent.
Every variant is published as a tag of a single image repository,
`ghcr.io/kbudde/openshell-agent`.

Each variant is composed from layers: a shared agent runtime plus the toolchains
and configuration a workload needs. OpenShell starts a login shell by default;
the OpenCode server can run as the sandbox main process, and agent state lives
in the persistent `/sandbox` workspace.

## Image catalog

| Variant   | Includes                                                                                  | Tag                                      |
| --------- | ----------------------------------------------------------------------------------------- | ---------------------------------------- |
| `base`    | OpenCode agent runtime, OpenShell configuration, bash                                     | `ghcr.io/kbudde/openshell-agent:base`    |
| `generic` | `base` + AI tools (serena, archify, uv), mise, vendored agent skills                      | `ghcr.io/kbudde/openshell-agent:generic` |
| `go`      | `generic` + Go toolchain (go, gopls, golangci-lint)                                       | `ghcr.io/kbudde/openshell-agent:go`      |
| `rust`    | `generic` + Rust toolchain (rustc, cargo, clippy, rust-analyzer, cargo-audit, cargo-deny) | `ghcr.io/kbudde/openshell-agent:rust`    |
| `full`    | `generic` + Go + Rust                                                                     | `ghcr.io/kbudde/openshell-agent:full`    |

Every variant is also published as `<variant>-v<semver>` (for example
`go-v0.2.0`). The moving `<variant>` tag tracks the newest release; there is no
`latest` tag. Images are built for `linux/amd64` and `linux/arm64`.

## Quick start

```bash
# Run the generic agent sandbox
openshell sandbox create --from ghcr.io/kbudde/openshell-agent:generic

# Attach provider credentials and a policy preset
openshell sandbox create \
  --from ghcr.io/kbudde/openshell-agent:go \
  --provider github \
  --policy policies/go.yaml

# Run the agent service and reach its API/UI from the host
openshell sandbox create --name agent --detach -- \
  opencode serve --hostname 0.0.0.0 --port 44444
openshell forward start 44444 agent
```

OpenShell starts `bash -l` when no command is given. To run the OpenCode server,
pass it as the sandbox main process as shown above; `OPENSHELL_AGENT_SERVER` is
not consulted by OpenShell itself.

## Templates

`scripts/templates.sh` creates one OpenShell sandbox template per variant from
`variants.yaml`:

```bash
mise run templates             # print the commands
mise run templates -- --apply  # create or update the templates on the gateway
openshell sandbox create --template generic
```

## Providers and profiles

Provider profiles in `profiles/` describe the credential boundary for an API
(the OpenCode endpoint, model providers, GitHub). Import them into a gateway,
then create providers from local credentials:

```bash
openshell profile lint --file profiles/<name>.yaml
openshell profile import --file profiles/<name>.yaml
openshell provider create --name <name> --type <profile> --from-existing
openshell sandbox create \
  --from ghcr.io/kbudde/openshell-agent:generic \
  --provider <name>
```

Credentials are never baked into the images; they are injected per sandbox by
the attached provider.

## Policies

`policies/<variant>.yaml` is a complete policy for the variant and
`policies/<variant>-audit.yaml` is the same policy with enforcement switched to
audit, for observing what a workload actually needs.

```bash
openshell policy lint policies/generic.yaml
openshell sandbox create \
  --from ghcr.io/kbudde/openshell-agent:generic \
  --policy policies/generic.yaml

# Iterate on a running sandbox
openshell policy get <sandbox-name> --base | sed '1,/^---$/d' > policy.yaml
openshell policy set <sandbox-name> --policy policy.yaml --wait
```

## Runtime contract

- Built from `nvcr.io/nvidia/base/ubuntu:24.04` (see `variants.yaml`).
- `USER 1000:1000`, no `VOLUME`, `WORKDIR /sandbox`.
- `HOME=/sandbox`, the persistent workspace mounted by OpenShell.
- OpenShell replaces the image entrypoint with its supervisor; the default
  command is `bash -l`.
- Run the agent service as the main process:
  `-- opencode serve --hostname 0.0.0.0 --port 44444`.
- Config lives in `/sandbox/.config/opencode`; system defaults in
  `/etc/opencode`.
- The health check only fails when something listens on the agent port but
  does not answer the OpenCode API.
- The Serena dashboard (`generic` and above) binds `127.0.0.1:24282`; forward
  the port on demand.

## Kubernetes gateway

The images and templates are compute-driver agnostic: the same tags run on a
gateway backed by Docker, Podman or Kubernetes. On Kubernetes the cluster must
be able to pull the image (push it to `ghcr.io` or to a registry the cluster can
reach), and `--cpu`/`--memory` map to the sandbox pod resources. Templates
created by `scripts/templates.sh` work unchanged. GPU scheduling is not
supported by these images. Gateway deployment (Helm, operator) is out of scope;
see the OpenShell documentation.

## Updating images

A published tag can move, but a running sandbox keeps its image until it is
stopped and updated through the gateway API:

1. `openshell sandbox stop <name>` and wait for the `Stopped` phase.
2. Read the sandbox with `GetSandbox` and keep its `resource_version`.
3. Call `openshell.v1.SandboxUpdates/UpdateSandbox` with the new image (use an
   immutable digest or a fresh version tag) and the expected resource version.
   There is no `sandbox update` CLI command in OpenShell 0.1.13.
4. `openshell sandbox start <name>` launches the updated workload.

Constraints: the update keeps the sandbox ID and the `/sandbox` workspace and
does not reseed it from the new image. The Docker driver supports image-only
updates and requires `persist_workspace = true`, locally cached source and
target images, no image-declared volumes, and an explicit numeric
`USER UID:GID` matching the recorded workload identity. Kubernetes also accepts
command and environment changes. Metadata-only updates work on every driver.

## Building locally

Tooling is managed by [mise](https://mise.jdx.dev); the variant matrix in
`variants.yaml` is shared by the scripts, mise tasks and CI.

```bash
mise run init               # install tools and git hooks
mise run render             # render build/Dockerfile from variants.yaml
mise run build              # build every variant, load into Docker
VARIANT=go mise run build:image
mise run check              # lint + format check + security scans
scripts/check-image.sh go   # metadata and runtime probe of a built image
```

`mise run build` builds variants in declaration order. Every variant is a stage
of one multi-stage Dockerfile, so a child variant reuses its parent's stages.

### Cross-platform builds

`scripts/build.sh --platform <platforms>` forwards the platform to buildx. An
arm64 build on an amd64 host needs QEMU/binfmt emulation (or a native arm64
runner):

```bash
# one-time: register arm64 emulation on an amd64 host
docker run --privileged --rm tonistiigi/binfmt --install arm64

# single-arch arm64 build: build the parent chain in order, loaded locally
scripts/build.sh --platform linux/arm64 base generic

# multi-arch image, pushed to the registry (parents first, via their tags)
docker buildx create --name multi --driver docker-container --use   # once
scripts/build.sh --push --platform linux/amd64,linux/arm64 full
```

`--load` accepts a single platform only; multi-platform output must be pushed
(or exported with buildx directly). Every layer maps `TARGETARCH`, so the same
Dockerfiles build for `amd64` and `arm64`.

## Repository layout

```text
.
├── variants.yaml          # variant matrix shared by scripts, mise and CI
├── feature.md             # living requirements document
├── layers/                # Dockerfile fragments and files, one directory per layer
├── base/ ... full/        # per-variant context.md and CHANGELOG.md
├── profiles/              # OpenShell provider profiles
├── policies/              # complete policy per variant (+ audit twins)
├── scripts/               # render, build, discover, check, templates, version
├── .github/workflows/     # lint, security and build pipelines
└── build/                 # generated Dockerfiles (gitignored)
```

`feature.md` is the living requirements document: decisions and scope changes
belong there. `CONTRIBUTING.md` covers authoring layers and variants, and
`AGENTS.md` covers the conventions coding agents must follow.
