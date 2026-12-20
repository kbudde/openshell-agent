# Changelog

All notable changes to this variant are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/) and the versions use
[Semantic Versioning](https://semver.org/).

## [generic-v0.6.1] - 2026-12-20

### Miscellaneous

- Bump dependencies (deps)

## [generic-v0.6.0] - 2026-12-20

### Features

- Install layer tools from per-layer mise.toml (mise)

### Refactor

- Install mise in base and manage opencode with it (layers)

## [generic-v0.5.0] - 2026-12-20

### Features

- Build each platform on its native runner (ci)

## [generic-v0.4.1] - 2026-12-20

### Bug Fixes

- Push bake targets through a registry output (ci)

## [generic-v0.4.0] - 2026-12-19

### Features

- Build variants as shared stages with a shared cache (ci)

## [generic-v0.3.1] - 2026-12-18

### Bug Fixes

- Do not fail the build on trivy findings (ci)

## [generic-v0.3.0] - 2026-12-18

### Bug Fixes

- Fetch full history for the publish range check (ci)

### Features

- Add security:image task for variant scans (scripts)
- Add Renovate dependency management (deps)

### Miscellaneous

- Bump pinned dependencies (deps)

## [generic-v0.2.1] - 2026-12-18

### Bug Fixes

- Publish every pushed release tag and run trivy directly (ci)

## [generic-v0.2.0] - 2026-12-18

### Bug Fixes

- Add uv for the mise pypi backend
- Ignore vendored agent skills in markdownlint (lint)
- Pin uv python to 3.13 for the skillspector install
- Run skillspector on python 3.13 for yara-python wheels
- Skip profile lint when no gateway is reachable (lint)
- Install the OpenShell CLI from the release tarball (ci)
- Make generated changelogs pass markdownlint (scripts)

### Build

- Add mise.lock for the pinned toolchain (base)
- Forward --platform for loaded builds and add --dry-run (base)

### CI

- Add commitlint, OpenShell asset lint and SkillSpector checks

### Documentation

- Document Kubernetes gateway, image updates and verified runtime items (base)
- Update feature.md statuses for verified items (base)
- Record verification limits in feature.md (base)
- Record verified --forward at sandbox create (base)
- Mark multi-arch output as verified (base)

### Features

- Add per-variant release automation (scripts)

### Miscellaneous

- Refresh skillspector pypi lock for python 3.13

## [generic-v0.1.0] - 2026-12-17

### Features

- Bootstrap OpenShell agent image repository
