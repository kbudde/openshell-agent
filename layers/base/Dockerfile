# renovate: datasource=github-releases depName=anomalyco/opencode extractVersion=^v(?<version>.*)$
ARG OPENCODE_VERSION=2.6.4
ARG APT_MIRROR=archive.ubuntu.com

USER root

# Bash with pipefail for the RUN steps of every layer.
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# Base packages. APT_MIRROR lets restricted environments point apt at a
# reachable Ubuntu mirror without changing the default.
RUN set -eux; \
    if [ "${APT_MIRROR}" != "archive.ubuntu.com" ]; then \
      for f in /etc/apt/sources.list /etc/apt/sources.list.d/*; do \
        [ -f "$f" ] || continue; \
        sed -i "s|archive.ubuntu.com|${APT_MIRROR}|g; s|security.ubuntu.com|${APT_MIRROR}|g" "$f"; \
      done; \
    fi; \
    apt-get update; \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      ca-certificates \
      curl \
      git \
      jq \
      less \
      procps \
      unzip \
      xz-utils; \
    rm -rf /var/lib/apt/lists/*

# Workload identity: reuse uid/gid 1000 when the base image has one. The home
# is the workspace because OpenShell mounts the persistent volume there and
# runs the workload with HOME=/sandbox.
RUN set -eux; \
    if ! getent group agent >/dev/null; then \
      if getent group 1000 >/dev/null; then \
        groupmod -n agent "$(getent group 1000 | cut -d: -f1)"; \
      else \
        groupadd -g 1000 agent; \
      fi; \
    fi; \
    if ! getent passwd agent >/dev/null; then \
      if getent passwd 1000 >/dev/null; then \
        old="$(getent passwd 1000 | cut -d: -f1)"; \
        usermod -l agent -g agent "$old"; \
      else \
        useradd -u 1000 -g agent -m -d /sandbox -s /bin/bash agent; \
      fi; \
    fi; \
    usermod -d /sandbox -s /bin/bash agent; \
    mkdir -p /sandbox; \
    chown 1000:1000 /sandbox

ENV HOME=/sandbox \
    PATH=/usr/local/bin:/usr/local/sbin:/usr/sbin:/usr/bin:/sbin:/bin \
    OPENCODE_CONFIG_DIR=/sandbox/.config/opencode \
    XDG_DATA_HOME=/sandbox/.local/share \
    XDG_CACHE_HOME=/sandbox/.cache \
    XDG_STATE_HOME=/sandbox/.local/state

# OpenCode is installed into a throwaway HOME and copied to /usr/local so it
# stays visible (read-only) under the sandbox filesystem policy.
USER agent
RUN set -eux; \
    export HOME=/tmp/opencode-install; \
    mkdir -p "$HOME"; \
    curl -fsSL https://opencode.ai/v2/install -o /tmp/opencode-install.sh; \
    bash /tmp/opencode-install.sh --version "${OPENCODE_VERSION}" --no-modify-path; \
    rm -f /tmp/opencode-install.sh

USER root
RUN set -eux; \
    install -m 0755 /tmp/opencode-install/.opencode/bin/opencode /usr/local/bin/opencode; \
    rm -rf /tmp/opencode-install; \
    opencode --version

COPY --chown=1000:1000 layers/base/files/opencode.json /sandbox/.config/opencode/opencode.json
COPY --chown=1000:1000 layers/base/files/AGENTS.md /sandbox/.config/opencode/AGENTS.md
COPY layers/base/files/profile.d/ /etc/profile.d/
COPY layers/base/files/healthcheck.sh /usr/local/bin/openshell-healthcheck
RUN chmod 0755 /usr/local/bin/openshell-healthcheck \
  && chown -R 1000:1000 /sandbox

WORKDIR /sandbox
USER 1000:1000

# OpenShell ignores the image ENTRYPOINT/CMD by default and starts `bash -l`;
# a service is started explicitly as the sandbox main process, e.g.
#   openshell sandbox create --name agent --detach -- opencode serve --hostname 0.0.0.0 --port 44444
CMD ["bash", "-l"]
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 CMD ["/usr/local/bin/openshell-healthcheck"]
