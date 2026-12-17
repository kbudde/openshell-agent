#!/usr/bin/env bash
# Healthy when no agent service is running. When something listens on the
# agent port, it must answer the OpenCode HTTP API.
set -euo pipefail

port="${OPENCODE_PORT:-44444}"
if curl -fsS --max-time 3 "http://127.0.0.1:${port}/global/health" >/dev/null 2>&1; then
	exit 0
fi
if (exec 3<>"/dev/tcp/127.0.0.1/${port}") 2>/dev/null; then
	echo "agent port ${port} is open but not healthy" >&2
	exit 1
fi
exit 0
