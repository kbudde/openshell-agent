# Go toolchain plus gopls and golangci-lint.
#
# The toolchain lives in /usr/local/go; /usr/local/go/bin is added to PATH by
# /etc/profile.d/openshell-agent.sh. GOTOOLCHAIN=local keeps builds inside the
# image from downloading a different toolchain: the version below is the
# pinned one.
# renovate: datasource=golang-version depName=go
ARG GO_VERSION=1.27.5
# renovate: datasource=go depName=golang.org/x/tools/gopls extractVersion=^v(?<version>.*)$
ARG GOPLS_VERSION=0.25.0
# renovate: datasource=github-releases depName=golangci/golangci-lint extractVersion=^v(?<version>.*)$
ARG GOLANGCI_LINT_VERSION=2.16.0
ARG GOSUMDB=sum.golang.org
ARG TARGETARCH

USER root

RUN set -eux; \
    case "$TARGETARCH" in \
      amd64) goarch=amd64 ;; \
      arm64) goarch=arm64 ;; \
      *) echo "unsupported TARGETARCH: $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    curl -fsSL "https://go.dev/dl/go${GO_VERSION}.linux-${goarch}.tar.gz" -o /tmp/go.tar.gz; \
    mkdir -p /usr/local; \
    tar -C /usr/local -xzf /tmp/go.tar.gz; \
    rm -f /tmp/go.tar.gz

ENV GOTOOLCHAIN=local

# gopls (LSP) and golangci-lint (lint) are built with the pinned toolchain.
# Module and build caches go to /tmp so they are not baked into the layer.
RUN set -eux; \
    export GOPATH=/tmp/go GOCACHE=/tmp/go-build GOBIN=/usr/local/bin GOSUMDB="${GOSUMDB}"; \
    /usr/local/go/bin/go install "golang.org/x/tools/gopls@v${GOPLS_VERSION}"; \
    /usr/local/go/bin/go install "github.com/golangci/golangci-lint/v2/cmd/golangci-lint@v${GOLANGCI_LINT_VERSION}"; \
    rm -rf /tmp/go /tmp/go-build

# Expose go/gofmt through /usr/local/bin as well (that directory is on PATH in
# non-login shells). Relative links stay valid inside the image.
RUN set -eux; \
    ln -sfn ../go/bin/go /usr/local/bin/go; \
    ln -sfn ../go/bin/gofmt /usr/local/bin/gofmt

RUN set -eux; \
    v=$(/usr/local/go/bin/go version); \
    case "$v" in "go version go${GO_VERSION} "*) ;; *) echo "unexpected go version: $v" >&2; exit 1 ;; esac; \
    v=$(gopls version); \
    case "$v" in *"gopls v${GOPLS_VERSION}"*) ;; *) echo "unexpected gopls version: $v" >&2; exit 1 ;; esac; \
    v=$(golangci-lint --version); \
    case "$v" in *"version ${GOLANGCI_LINT_VERSION}"*) ;; *) echo "unexpected golangci-lint version: $v" >&2; exit 1 ;; esac; \
    chown -R 1000:1000 /sandbox

USER 1000:1000
