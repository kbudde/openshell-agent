# generic

The default development sandbox: `base` plus AI tooling, mise and the vendored
agent skills.

## Contents

- Everything in `base`.
- AI tools: serena (installed with uv), archify, and uv itself. The Serena
  dashboard binds `127.0.0.1:24282`; forward the port on demand. Serena MCP is
  configured but disabled by default.
- mise for per-workspace tool versions, with its data under
  `/sandbox/.local/share/mise`.
- Vendored skills from `.agents/skills`, available to the agent from
  `/sandbox/.agents/skills`.

## When to use it

Use `generic` as the everyday agent sandbox when you do not need a compiler
toolchain, or as the parent for `go`, `rust` and `full`.
