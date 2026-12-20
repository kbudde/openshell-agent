## Decisions

- Port all applicable sbx-images kits - (decided)
- Layered image composition - (decided)
- Variants as stages of one multi-stage Dockerfile - (decided)
- Shared GHA cache scope across variants - (decided)
- Ship provider profiles, policy presets and sandbox templates - (decided)
- Registry host: ghcr.io - (decided)
- Registry namespace: ghcr.io/kbudde - (decided)
- Single image repository, variants as tags - (decided)
- Tags: `<variant>` plus `<variant>-v<semver>` - (decided)
- One directory per variant - (decided)
- Base image: `nvcr.io/nvidia/base/ubuntu:24.04` - (decided)
- Non-root numeric `USER`, no `VOLUME` - (decided)
- UID/GID from base image (fallback 1000:1000) - (decided)
- WorkingDir unset or `/sandbox` - (decided)
- Variants independent and combinable - (decided)
- Canonical main process: `bash -l` - (decided)
- Agent service started explicitly as the sandbox main process - (decided)
- No MCP servers - (decided)
- opencode config: baked + env overrides - (decided)
- Healthcheck only with the agent service - (decided)
- Templates: one per variant, no compute defaults - (decided)
- GPU support - (not planned)
- Standard labels: variant, version, source - (decided)
- Variant names: base, generic, go, rust, full - (decided)
- `generic` = base + mise + ai-tools + skills - (decided)
- `go` and `rust` build on `generic` - (decided)
- `full` = generic + go + rust - (decided)
- Variant matrix in a repo file shared by mise and CI - (decided)
- Agent state in sandbox workspace - (decided)
- Templates as CLI script - (decided)
- Provider profiles: opencode endpoint, model providers, GitHub - (decided)
- Enforcement: enforce - (decided)
- L7 presets per API - (decided)
- Binary scoping per tool - (decided)
- Writable paths: workspace + home caches - (decided)
- Go/Cargo caches in `/sandbox/.cache` - (decided)
- mise data in `/sandbox/.local/share/mise` - (decided)
- Per-layer `mise.toml` for tool versions - (implemented)
- Image tools via mise system installs (`/usr/local/share/mise`) - (implemented)
- Shell env via `/etc/profile.d` - (decided)
- Home directory: `/sandbox` (workspace, OpenShell session home) - (decided)
- Variant matrix: `variants.yaml` - (decided)
- Commit scopes: variant names - (decided)
- CHANGELOG per variant - (decided)
- Policy composition: complete per variant - (decided)
- Audit policy variants - (decided)
- No network middleware - (decided)
- Read-only paths: base image plus OpenShell baseline - (decided)
- Drivers: Docker, Podman, Kubernetes - (decided)
- Service access: forward + expose - (decided)
- Kubernetes: standard templates + docs - (decided)
- Image update: documented, not scripted - (decided)
- Serena MCP config file, disabled by default - (decided)

## Purpose

- OCI workload images for OpenShell sandboxes - (implemented: base, generic, go)
- OpenShell-native configuration assets - (implemented: profiles, policies)
- Port of the sbx-images kit set - (implemented: skills, ai-tools, mise, go)
- Multi-arch output: linux/amd64, linux/arm64 - (implemented)

## Usage Model

### Sandbox Creation

- Agent sandbox from image: `openshell sandbox create --from <image>:<variant> --provider <profile>` - (implemented)
- Workload from template: `openshell sandbox create --template <name>` - (implemented: template CRUD)
- Toolchain sandbox from layered image - (implemented: go)
- Local gateway on Docker or Podman - (implemented: Docker)
- Kubernetes gateway - (planned)
- Detached agent service: `--detach` - (implemented)
- Non-interactive command: `openshell sandbox exec -- <command>` - (implemented)
- Port forward: `--forward 44444` - (implemented: `--forward` at create and forward start/stop)
- Custom compute sizing: `--cpu`, `--memory` - (implemented)
- GPU support: `--gpu` - (not planned)
- BYOC: local build then `--from <tag>` - (implemented)

### Providers

- Credentials attached per sandbox via `--provider` - (implemented)
- No credentials baked into image layers - (implemented)
- Inference via attached provider and native base URL - (planned)
- Provider readiness check after attach - (planned)

### Policies

- Initial policy via `--policy <file>` - (implemented)
- Iteration via `openshell policy get/set --wait` - (implemented)
- Offline validation via `openshell policy lint` - (implemented)
- Static fields (filesystem, landlock, process) set at create - (implemented)
- Live-updatable network rules only - (implemented)
- Approval mode `manual` for agent rule proposals - (decided)

### Ports and Services

- Agent UI/API on port 44444 - (implemented: server)
- Serena dashboard on port 24282, forwarded on demand - (implemented: dashboard on 127.0.0.1)
- Service exposure via `openshell service expose` - (implemented: command)
- `--expose` at create time - (implemented)

### Image Updates

- Documented update flow: stop → UpdateSandbox → start - (implemented: documented)
- Docker constraints: cached images, numeric `USER`, no `VOLUME`, `persist_workspace` - (implemented: documented)

## sbx-images Inventory

### opencode2

- Agent workload (opencode 2.5.1) → base agent image - (implemented)
- Web service on port 44444 → forwarded port - (implemented: server)
- Runtime credential injection → provider profile - (implemented)
- AGENTS.md agent context → baked config - (implemented)
- MCP gateway registration → - (not planned)
- Network allowlist (opencode.ai, models.dev, npm) → policy preset - (implemented)

### skills

- Skills, agents and tools sync → baked agent config - (implemented)
- OKF_BASE environment - (not planned)
- okf agent - (not planned)
- PyYAML venv for OKF validator - (not planned)

### ai-tools-mixin

- serena 2.1.0 MCP server → ai-tools layer - (implemented)
- archify skill → ai-tools layer - (implemented)
- pypi/npm network access → policy preset - (implemented)
- Serena dashboard port 24282 → 127.0.0.1, forward on demand - (decided)

### go-mixin

- Go 1.27.5, gopls, golangci-lint → go layer - (implemented)
- Go module cache volume (2g) → `/sandbox/.cache/go` - (decided)
- proxy.golang.org access → policy preset - (implemented)

### rust-mixin

- Rust 1.100.1, rustfmt, clippy, rust-analyzer, rust-src → rust layer - (implemented)
- cargo-audit 0.23.0, cargo-deny 0.22.3 → rust layer - (implemented)
- Cargo cache volume (4g) → `/sandbox/.cache/cargo` - (decided)
- crates.io, github.com, static.rust-lang.org access → policy preset - (implemented)

### mise-mixin

- mise 2026.12.3 → mise layer - (implemented)
- Workspace tool install → baked at build; optional install preset - (decided)
- Install-phase network → optional `mise-install` preset - (decided)
- Shell integration via `/etc/profile.d` - (implemented)

## Images

### agent

- Single image repository with variant tags - (decided)
- Registry host `ghcr.io` - (decided)
- Registry namespace `ghcr.io/kbudde` - (decided)
- Tag scheme: `<variant>` plus `<variant>-v<semver>` - (decided)
- Base image: `nvcr.io/nvidia/base/ubuntu:24.04` - (decided)
- Gateway can override the workload image - (note)
- Non-root numeric `USER` - (decided)
- UID/GID from base image (fallback 1000:1000) - (decided)
- Matching `/etc/passwd` and `/etc/group` entries - (implemented)
- Home path from the image user's `/etc/passwd` entry - (decided)
- `/etc/passwd` home matches the `/sandbox` workspace - (decided)
- Baked config seeded into `/sandbox/.config/opencode` - (decided)
- System config defaults in `/etc/opencode` - (decided)
- Home directory: `/sandbox` (workspace, OpenShell session home) - (decided)
- WorkingDir unset or `/sandbox` - (decided)
- No Dockerfile `VOLUME` declarations - (implemented)
- opencode install pinned by build ARG - (implemented: 2.5.1)
- opencode server on `0.0.0.0:44444` - (implemented)
- Baked skills from `.agents/skills` - (implemented)
- Baked AGENTS.md sandbox guidance - (implemented)
- MCP servers - (not planned)
- No API keys or tokens in layers - (implemented)
- Provider/model config: baked + env overrides - (decided)
- Agent state in persistent workspace `/sandbox` - (decided)
- Agent config under `$HOME/.config/opencode` - (implemented)
- Canonical main process: `bash -l` - (decided)
- Entrypoint starts `opencode serve`, then `exec bash -l` - (decided)
- Healthcheck only when the agent service runs - (decided)
- Bash login shell available - (implemented)

### combinations

- Generated FROM chain - (decided)
- Variant matrix file drives mise and CI - (decided)
- Variant matrix: `variants.yaml` - (decided)
- `generic` = base + mise + ai-tools + skills - (decided)
- `go` = generic + go - (decided)
- `rust` = generic + rust - (decided)
- `full` = generic + go + rust - (decided)
- `variants.yaml` schema: image, variants, extends, layers - (implemented)

### skills

- Layer on agent image - (implemented)
- Copy `.agents/skills` - (implemented)
- Verify `skills-lock.json` at build - (implemented)
- Opencode agents, commands, tools - (not planned for v0.1)
- OKF validator environment - (not planned)
- OKF_BASE environment - (not planned)

### ai-tools

- Layer on agent image - (implemented)
- serena via uv tool - (implemented)
- archify via skills CLI - (implemented)
- Serena MCP config as its own file in the profile folder - (decided)
- Serena MCP disabled by default - (decided)
- Serena config: `~/.config/opencode/profiles/serena.json` - (decided)
- Activation via toggle script (merges `mcp.servers.serena`) - (decided)
- No generic include for arbitrary config files - (verified)
- Serena dashboard binds `127.0.0.1:24282` - (decided)
- uv available; PyYAML not needed - (implemented: uv 0.9.30)

### go

- Layer on agent image - (implemented)
- Go toolchain pinned by ARG - (implemented: 1.27.5)
- gopls - (implemented: 0.23.0)
- golangci-lint - (implemented: 2.14.0)
- Module cache: `/sandbox/.cache/go` - (decided)
- Go environment integration - (implemented)

### rust

- Layer on agent image - (implemented)
- Rust toolchain pinned by ARG - (implemented: 1.100.1)
- rustfmt, clippy, rust-analyzer, rust-src - (implemented)
- cargo-audit and cargo-deny - (implemented)
- Cargo cache: `/sandbox/.cache/cargo` - (decided)
- Shell environment integration - (implemented)

### mise

- Layer on agent image - (implemented)
- mise pinned by ARG - (implemented: 2026.12.3)
- Shell activation - (implemented)
- mise data: `/sandbox/.local/share/mise` - (decided)
- No automatic workspace tool install - (decided)
- Optional `mise-install` policy preset - (decided)

## OpenShell Configuration

### Provider Profiles

- opencode.ai profile - (decided)
- Model provider profiles (anthropic, openai, ...) - (decided)
- GitHub profile - (decided)
- Profile lint in CI - (implemented)
- Import instructions - (implemented: README)
- Profile versioning: OpenShell minor + repo semver - (decided)

### Policy Presets

- Base agent policy (filesystem, process, landlock) - (implemented)
- opencode network preset - (implemented)
- github network preset - (implemented)
- go network preset - (implemented)
- rust network preset - (implemented)
- mise install-phase preset - (implemented: generic policy)
- ai-tools pypi/npm preset - (implemented)
- Enforcement default: enforce - (decided)
- L7 presets per API - (decided)
- Binary scoping per tool - (decided)
- Binary paths are real paths, not symlinks - (implemented)
- Binary scoping accounts for interpreters - (implemented)
- `allow_encoded_slash: true` for npm registry - (implemented)
- Writable paths: workspace + home caches - (decided)
- Complete policy per variant: `policies/<variant>.yaml` - (decided)
- Audit twin: `policies/<variant>-audit.yaml` - (decided)
- `version: 1` - (implemented)
- Explicit `include_workdir: true` - (implemented)
- Network middleware - (not planned)
- Read-only paths: base image plus OpenShell baseline - (decided)
- `/sys/fs/cgroup` read-only for container limits - (decided)
- Policy lint in CI - (implemented)

### Sandbox Templates

- One template per variant - (decided)
- No compute defaults - (decided)
- GPU support - (not planned)
- Template creation via `scripts/templates.sh` - (decided)
- Standard labels: variant, version, source - (decided)
- No default env in templates - (decided)
- Warm capacity (`--ready-within`, `--max-burst`) - (documented only)

## Repository Layout

- One directory per variant - (decided)
- Variant names: base, generic, go, rust, full - (decided)
- Variant discovery - (implemented: `scripts/discover-images.sh`)
- Per-variant `context.md` - (implemented)
- `profiles/*.yaml` - (implemented)
- `policies/*.yaml` - (implemented)
- `scripts/templates.sh` from `variants.yaml` (`--apply`) - (decided)
- `scripts/discover-images.sh` - (implemented)
- `scripts/check-image.sh` - (implemented)
- `mise.toml` - (implemented)
- `mise.lock` - (implemented)
- `variants.yaml` - (decided)
- `.github/workflows/` - (implemented)
- `README.md` - (implemented)
- `CONTRIBUTING.md` - (implemented)
- `AGENTS.md` - (implemented)
- `feature.md` - (implemented: v0.1)

## Tooling

### mise Tasks

- `mise run init` - (implemented)
- `mise run lint` - (implemented)
- `mise run format` - (implemented)
- `mise run fmt-check` - (implemented)
- `mise run security` - (implemented)
- `mise run build` - (implemented)
- `mise run build:image` - (implemented)
- `mise run build:version` - (implemented)
- `mise run check` - (implemented)
- `mise run renovate` - (implemented)
- lefthook pre-commit - (implemented)

### Lint and Format

- hadolint - (implemented)
- yamllint - (implemented)
- shellcheck - (implemented)
- actionlint - (implemented)
- markdownlint - (implemented)
- shfmt - (implemented)
- dockerfmt - (implemented)
- prettier - (implemented)

### Security

- trivy filesystem scan - (implemented: workflow)
- SkillSpector on `.agents/skills` - (implemented)
- gitleaks - (implemented: workflow)
- zizmor - (implemented: workflow)

## CI

- Lint workflow - (implemented)
- Security workflow - (implemented)
- Build workflow - (implemented)
- Change detection per image path - (implemented)
- Shared changes rebuild all images - (implemented)
- PR builds cache-only - (implemented)
- Main builds push multi-arch - (implemented: workflow)
- Publish only on version bump - (implemented)
- Publish list from the pushed tag range - (implemented)
- Shared-stage builds via buildx bake - (implemented)
- Native per-platform runners (amd64 + arm64) - (implemented)
- Multi-arch manifest merge - (implemented)
- Nightly rebuild - (implemented)
- Trivy image scan on publish - (implemented)
- SBOM artifact on publish - (implemented)
- SARIF upload - (implemented)
- Pinned action SHAs - (implemented)
- Commitlint on PR titles - (implemented)
- Concurrency cancellation - (implemented)
- Matrix `fail-fast: false` - (implemented)

## Versioning and Release

- Per-variant semver - (implemented)
- git-cliff from conventional commits - (implemented)
- Commit scopes match variant names - (decided)
- Seed tag `<variant>-v0.1.0` - (implemented)
- Release automation: `mise run release` - (implemented)
- No bump, no publish - (implemented)
- Registry: `ghcr.io/kbudde` - (decided)
- Moving `<variant>` tag - (decided)
- CHANGELOG per variant - (decided)
- No `latest` tag - (not planned)
- OCI labels (source, revision, version) - (implemented)

## Documentation

- README overview - (implemented)
- README image catalog - (implemented)
- README usage examples - (implemented)
- CONTRIBUTING authoring guide - (implemented)
- AGENTS.md for this repo - (implemented)
- feature.md as living requirements - (implemented: v0.1)

## Existing State

- `.agents/skills` from ai-openshell/openshell - (implemented: commit 8638f2a)
- `openshell-cli` skill - (implemented: commit 8638f2a)
- `generate-sandbox-policy` skill - (implemented: commit 8638f2a)
- `debug-inference` skill - (implemented: commit 8638f2a)
- `debug-openshell-cluster` skill - (implemented: commit 8638f2a)
- `skills-lock.json` - (implemented: schema v2)

## Verification Limits

- Kubernetes gateway - (blocked: no Kubernetes cluster)
- Inference via attached provider - (blocked: real provider credentials)
- Provider readiness check - (blocked: real provider credentials)

## Out of Scope

- sbx kit manifests (BuildKit YAML frontends) - (not planned)
- `sbx` CLI integration - (not planned)
- Gateway deployment (Helm, systemd, packages) - (not planned)
- Model server or inference hosting - (not planned)
- Windows and macOS workload images - (not planned)
- Forking upstream OpenShell skills - (not planned)
