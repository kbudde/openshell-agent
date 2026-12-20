# AI tools: uv, Node.js, Serena and the skills CLI.
#
# Tool versions live in mise.toml (Renovate updates them) and are installed
# system-wide by scripts/mise-install.sh. archify is distributed through the
# skills CLI and keeps its version here.
# renovate: datasource=github-tags depName=tt-a1i/archify
ARG ARCHIFY_VERSION=v3.4.0

USER root

COPY layers/ai-tools/mise.toml /tmp/mise/ai-tools/mise.toml
COPY scripts/mise-install.sh /tmp/mise/mise-install.sh
RUN bash /tmp/mise/mise-install.sh /tmp/mise/ai-tools

COPY layers/ai-tools/files/serena-toggle /usr/local/bin/serena-toggle
COPY --chown=1000:1000 profiles/serena.json /sandbox/.config/opencode/profiles/serena.json
RUN chmod 0755 /usr/local/bin/serena-toggle

# Serena keeps its global config in ~/.serena. Initialise it as the workload
# user so the workspace files end up owned by uid 1000, and pin the dashboard
# to loopback (port 24282 is forwarded on demand).
USER 1000:1000
RUN set -eux; \
    export HOME=/sandbox; \
    export MISE_DATA_DIR=/usr/local/share/mise; \
    export PATH="${MISE_DATA_DIR}/shims:${PATH}"; \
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
USER 1000:1000
RUN set -eux; \
    export HOME=/sandbox; \
    export MISE_DATA_DIR=/usr/local/share/mise; \
    export PATH="${MISE_DATA_DIR}/shims:${PATH}"; \
    export npm_config_cache=/tmp/npm-cache; \
    export DISABLE_TELEMETRY=1 DO_NOT_TRACK=1; \
    skills add "tt-a1i/archify@${ARCHIFY_VERSION}" --skill archify -g --agent opencode -y; \
    test -f "$HOME/.agents/skills/archify/SKILL.md"; \
    rm -rf /tmp/npm-cache
