# Go toolchain plus gopls and golangci-lint.
#
# Tool versions live in mise.toml (Renovate updates them) and are installed
# system-wide by scripts/mise-install.sh. mise activate exposes them at
# runtime; GOTOOLCHAIN=local keeps builds inside the image from downloading a
# different toolchain.
ARG GOSUMDB=sum.golang.org

USER root

ENV GOTOOLCHAIN=local

COPY layers/go/mise.toml /tmp/mise/go/mise.toml
COPY scripts/mise-install.sh /tmp/mise/mise-install.sh
RUN GOSUMDB="${GOSUMDB}" bash /tmp/mise/mise-install.sh /tmp/mise/go

RUN set -eux; \
    export MISE_DATA_DIR=/usr/local/share/mise; \
    export PATH="${MISE_DATA_DIR}/shims:${PATH}"; \
    go version; \
    gopls version; \
    golangci-lint --version; \
    chown -R 1000:1000 /sandbox

USER 1000:1000
