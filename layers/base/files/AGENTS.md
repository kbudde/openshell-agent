# Agent environment

You run inside an OpenShell sandbox created from an `openshell-agent` image.

## Workspace and home

- `HOME` is `/sandbox`, the workspace mounted by OpenShell. It persists
  across sandbox restarts, including caches and tool data.
- OpenCode config lives in `/sandbox/.config/opencode`; system defaults are
  read from `/etc/opencode` and take lower precedence.
- The filesystem outside the workspace is mostly read-only. `/usr`,
  `/usr/local`, `/etc` and `/lib` are read-only; `/tmp` is writable.

## Network

- Egress is filtered by an OpenShell policy. Requests to hosts outside the
  policy fail; do not try to bypass it. Ask the user to extend the policy.
- When a request is blocked, the proxy response explains the rule and what to
  do next.

## Shell environment

- Login shells source `/etc/profile.d/openshell-agent.sh`, which sets
  `PATH`, `MISE_DATA_DIR`, `GOPATH`, `CARGO_HOME` and related variables.
- Use `bash -l -c '<command>'` when a tool is not on `PATH`.

## Services and ports

- OpenShell starts `bash -l` by default. To run the OpenCode server, start it
  as the sandbox main process, for example
  `openshell sandbox create --name agent --detach -- opencode serve --hostname 0.0.0.0 --port 44444`,
  then expose or forward port 44444.
- The Serena dashboard binds `127.0.0.1:24282`; forward the port on demand.
- Serena MCP is configured but disabled by default. Toggle it with
  `serena-toggle enable|disable|status`.

## Toolchains

- mise manages tool versions; workspace tool installs are explicit, not
  automatic. `mise install` needs network access to the tool sources.
- Go and Rust (when present in the variant) are under `/usr/local`, with
  caches in the workspace.
