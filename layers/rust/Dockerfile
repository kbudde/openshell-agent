# Rust toolchain via rustup plus cargo-audit and cargo-deny.
#
# The toolchain lives in /usr/local/rustup; RUSTUP_HOME and CARGO_HOME are
# exported by /etc/profile.d/openshell-agent.sh. CARGO_HOME here is only a
# throwaway install directory: at runtime the cargo cache is in the workspace.
# renovate: datasource=github-releases depName=rust-lang/rust
ARG RUST_VERSION=1.100.1
# renovate: datasource=crate depName=cargo-audit
ARG CARGO_AUDIT_VERSION=0.23.0
# renovate: datasource=crate depName=cargo-deny
ARG CARGO_DENY_VERSION=0.22.3
ARG APT_MIRROR=archive.ubuntu.com
ARG TARGETARCH

USER root

# Native build dependencies: the rustup toolchain and the cargo-installed
# tools link against the system linker; some crates' build scripts need
# pkg-config or perl. APT_MIRROR lets restricted environments point apt at a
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
      build-essential \
      ca-certificates \
      curl \
      perl \
      pkg-config; \
    rm -rf /var/lib/apt/lists/*

# Install the pinned toolchain with rustup. The profile is minimal;
# rustfmt/clippy (format + lint), rust-analyzer (LSP) and rust-src (stdlib
# sources for rust-analyzer) are added as components.
RUN set -eux; \
    case "$TARGETARCH" in \
      amd64) host_triple=x86_64-unknown-linux-gnu ;; \
      arm64) host_triple=aarch64-unknown-linux-gnu ;; \
      *) echo "unsupported TARGETARCH: $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    export RUSTUP_HOME=/usr/local/rustup CARGO_HOME=/tmp/cargo-home; \
    curl -fsSL "https://static.rust-lang.org/rustup/dist/${host_triple}/rustup-init" -o /tmp/rustup-init; \
    chmod 0755 /tmp/rustup-init; \
    /tmp/rustup-init -y --no-modify-path --profile minimal --default-toolchain "${RUST_VERSION}-${host_triple}"; \
    "$CARGO_HOME/bin/rustup" component add --toolchain "${RUST_VERSION}-${host_triple}" rustfmt clippy rust-analyzer rust-src; \
    rm -f /tmp/rustup-init

# cargo-audit (RustSec advisories) and cargo-deny (licenses/bans/advisories),
# mirroring the setup-infra skill's Rust reference and golangci-lint's role in
# the Go layer.
RUN set -eux; \
    export RUSTUP_HOME=/usr/local/rustup CARGO_HOME=/tmp/cargo-home PATH="/tmp/cargo-home/bin:${PATH}"; \
    cargo install --locked --root /usr/local cargo-audit --version "${CARGO_AUDIT_VERSION}"; \
    cargo install --locked --root /usr/local cargo-deny --version "${CARGO_DENY_VERSION}"

# Link the real toolchain binaries into /usr/local/bin (relative links, so
# rustc & friends find their sysroot without RUSTUP_HOME being set), keep the
# rustup proxy for `rustup target/component add`, and drop the download cache.
RUN set -eux; \
    tc_bin=$(echo /usr/local/rustup/toolchains/*/bin); \
    tc_rel=${tc_bin#/usr/local/}; \
    cp /tmp/cargo-home/bin/rustup /usr/local/bin/rustup; \
    for bin in rustc cargo rust-analyzer rustfmt cargo-fmt clippy-driver cargo-clippy; do \
      ln -sfn "../${tc_rel}/${bin}" "/usr/local/bin/${bin}"; \
    done; \
    chown -R 1000:1000 /usr/local/rustup; \
    rm -rf /usr/local/rustup/downloads /usr/local/rustup/tmp /tmp/cargo-home; \
    v=$("$tc_bin/rustc" --version); case "$v" in "rustc ${RUST_VERSION} "*) ;; *) echo "unexpected rustc: $v" >&2; exit 1 ;; esac; \
    v=$("$tc_bin/cargo" --version); case "$v" in "cargo ${RUST_VERSION} "*) ;; *) echo "unexpected cargo: $v" >&2; exit 1 ;; esac; \
    v=$(/usr/local/bin/cargo-audit --version); case "$v" in "cargo-audit ${CARGO_AUDIT_VERSION}"*) ;; *) echo "unexpected cargo-audit: $v" >&2; exit 1 ;; esac; \
    v=$(/usr/local/bin/cargo-deny --version); case "$v" in "cargo-deny ${CARGO_DENY_VERSION}"*) ;; *) echo "unexpected cargo-deny: $v" >&2; exit 1 ;; esac

USER 1000:1000
