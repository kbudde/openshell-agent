# renovate: datasource=github-releases depName=jdx/mise extractVersion=^v(?<version>.*)$
ARG MISE_VERSION=2026.12.7
ARG TARGETARCH

USER root

# mise is a single self-contained binary. The musl build is static, so it runs
# unchanged on glibc and musl base images. Workspace tools are not installed at
# build time; the base profile.d activates mise when it is on PATH.
RUN set -eux; \
    case "${TARGETARCH}" in \
      amd64) mise_arch=x64 ;; \
      arm64) mise_arch=arm64 ;; \
      *) echo "unsupported TARGETARCH: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    curl -fsSL -o /usr/local/bin/mise \
      "https://github.com/jdx/mise/releases/download/v${MISE_VERSION}/mise-v${MISE_VERSION}-linux-${mise_arch}-musl"; \
    chmod 0755 /usr/local/bin/mise; \
    case "$(mise --version)" in \
      "${MISE_VERSION}"*) ;; \
      *) echo "mise --version does not start with ${MISE_VERSION}" >&2; exit 1 ;; \
    esac; \
    chown -R 1000:1000 /sandbox

# Keep the system shims on PATH for non-login shells (sandbox exec). Login
# shells additionally activate mise for the workspace tools.
ENV PATH=/usr/local/share/mise/shims:${PATH}

USER 1000:1000
