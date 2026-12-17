# base

The minimal agent runtime: Ubuntu 24.04 from the NVIDIA base image, the pinned
OpenCode agent, and the OpenShell workload identity.

## Contents

- OpenCode installed to `/usr/local/bin/opencode`, with the version pinned by a
  build `ARG`.
- User `agent` with uid/gid `1000`; home and workspace are `/sandbox`.
- OpenCode config seeded in `/sandbox/.config/opencode`, with system defaults
  in `/etc/opencode`.
- Shell environment in `/etc/profile.d/openshell-agent.sh`.
- Entrypoint is replaced by the OpenShell supervisor; the default command is
  `bash -l`, and the agent service runs as the main process when passed
  explicitly (`-- opencode serve --hostname 0.0.0.0 --port 44444`).
- Health check that only fails when the agent port is open but unhealthy.

## When to use it

Use `base` when you want the agent runtime without extra toolchains, or as the
parent for a custom variant.
