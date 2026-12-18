# renovate: datasource=github-releases depName=astral-sh/uv
ARG UV_VERSION=0.13.15
# renovate: datasource=github-releases depName=nodejs/node extractVersion=^v(?<version>\d+\.\d+\.\d+)$
ARG NODE_VERSION=22.24.0
# renovate: datasource=pypi depName=serena-agent
ARG SERENA_VERSION=2.1.0
# renovate: datasource=npm depName=skills
ARG SKILLS_VERSION=1.11.0
# renovate: datasource=github-tags depName=tt-a1i/archify
ARG ARCHIFY_VERSION=v3.3.5
ARG TARGETARCH

USER root

# uv/uvx are shipped as per-platform tarballs containing both binaries.
RUN set -eux; \
    case "${TARGETARCH}" in \
      amd64) uv_arch=x86_64 ;; \
      arm64) uv_arch=aarch64 ;; \
      *) echo "unsupported TARGETARCH: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    tmp="$(mktemp -d)"; \
    curl -fsSL -o "$tmp/uv.tar.gz" \
      "https://github.com/astral-sh/uv/releases/download/${UV_VERSION}/uv-${uv_arch}-unknown-linux-gnu.tar.gz"; \
    tar -xzf "$tmp/uv.tar.gz" -C "$tmp"; \
    install -m 0755 "$tmp/uv-${uv_arch}-unknown-linux-gnu/uv" /usr/local/bin/uv; \
    install -m 0755 "$tmp/uv-${uv_arch}-unknown-linux-gnu/uvx" /usr/local/bin/uvx; \
    rm -rf "$tmp"; \
    uv --version; \
    uvx --version

# Node.js powers the skills CLI (npx) used below. It is unpacked into
# /usr/local/node with symlinks in /usr/local/bin so it stays visible under
# the sandbox filesystem policy.
RUN set -eux; \
    case "${TARGETARCH}" in \
      amd64) node_arch=x64 ;; \
      arm64) node_arch=arm64 ;; \
      *) echo "unsupported TARGETARCH: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    node_tarball="node-v${NODE_VERSION}-linux-${node_arch}.tar.xz"; \
    tmp="$(mktemp -d)"; \
    curl -fsSL -o "$tmp/$node_tarball" "https://nodejs.org/dist/v${NODE_VERSION}/$node_tarball"; \
    curl -fsSL -o "$tmp/SHASUMS256.txt" "https://nodejs.org/dist/v${NODE_VERSION}/SHASUMS256.txt"; \
    expected="$(awk -v f="$node_tarball" '$2 == f { print $1 }' "$tmp/SHASUMS256.txt")"; \
    [ -n "$expected" ]; \
    actual="$(sha256sum "$tmp/$node_tarball")"; \
    case "$actual" in \
      "$expected "*) ;; \
      *) echo "checksum mismatch for $node_tarball" >&2; exit 1 ;; \
    esac; \
    mkdir -p /usr/local/node; \
    tar -xJf "$tmp/$node_tarball" -C /usr/local/node --strip-components=1; \
    for bin in node npm npx; do \
      ln -sf "/usr/local/node/bin/$bin" "/usr/local/bin/$bin"; \
    done; \
    rm -rf "$tmp"; \
    node --version; \
    npm --version

# Serena runs from a uv-managed Python 3.13 tool environment. The interpreter
# and the tool venv both live under /usr/local so the runtime (uid 1000) can
# still execute them when only /usr/local is visible.
RUN set -eux; \
    export UV_TOOL_BIN_DIR=/usr/local/bin; \
    export UV_TOOL_DIR=/usr/local/share/uv/tools; \
    export UV_PYTHON_INSTALL_DIR=/usr/local/share/uv/python; \
    export UV_CACHE_DIR=/tmp/uv-cache; \
    uv tool install --python 3.13 "serena-agent==${SERENA_VERSION}"; \
    rm -rf /tmp/uv-cache; \
    test -x /usr/local/bin/serena

COPY layers/ai-tools/files/serena-toggle /usr/local/bin/serena-toggle
COPY --chown=1000:1000 profiles/serena.json /sandbox/.config/opencode/profiles/serena.json
RUN chmod 0755 /usr/local/bin/serena-toggle

# Serena keeps its global config in ~/.serena. Initialise it as the workload
# user so the workspace files end up owned by uid 1000, and pin the dashboard
# to loopback (port 24282 is forwarded on demand).
USER 1000:1000
RUN set -eux; \
    export HOME=/sandbox; \
    serena --version; \
    serena init; \
    cfg="$HOME/.serena/serena_config.yml"; \
    test -f "$cfg"; \
    if grep -q '^web_dashboard_listen_address:' "$cfg"; then \
      sed -i 's|^web_dashboard_listen_address:.*|web_dashboard_listen_address: 127.0.0.1|' "$cfg"; \
    else \
      printf '\nweb_dashboard_listen_address: 127.0.0.1\n' >>"$cfg"; \
    fi; \
    grep -qx 'web_dashboard_listen_address: 127.0.0.1' "$cfg"; \
    test "$(stat -c '%u:%g' "$HOME/.serena")" = "1000:1000"

# archify is an agent skill distributed through the skills CLI. `-g` installs
# into ~/.agents/skills where OpenCode discovers global skills; the repo ships
# several skills, so select only archify and pin its release tag. Telemetry and
# audit calls are disabled because the build network is filtered.
RUN set -eux; \
    export HOME=/sandbox; \
    export npm_config_cache=/tmp/npm-cache; \
    export DISABLE_TELEMETRY=1 DO_NOT_TRACK=1; \
    npx -y "skills@${SKILLS_VERSION}" add "tt-a1i/archify@${ARCHIFY_VERSION}" --skill archify -g --agent opencode -y; \
    test -f "$HOME/.agents/skills/archify/SKILL.md"; \
    rm -rf /tmp/npm-cache

USER 1000:1000
