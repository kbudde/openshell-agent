# shellcheck shell=bash
# Shell environment for the OpenShell agent images.
# Sourced by login shells through /etc/profile.d.

export OPENCODE_CONFIG_DIR="${OPENCODE_CONFIG_DIR:-$HOME/.config/opencode}"

path_prepend() {
	case ":$PATH:" in
	*":$1:"*) ;;
	*) PATH="$1:$PATH" ;;
	esac
}

path_prepend "$HOME/.local/bin"
path_prepend /usr/local/go/bin
path_prepend "${GOPATH:-$HOME/go}/bin"
path_prepend "${CARGO_HOME:-$HOME/.cargo}/bin"
export PATH

# Persistent tool data and caches live in the sandbox workspace.
export MISE_DATA_DIR="${MISE_DATA_DIR:-$HOME/.local/share/mise}"
export MISE_CACHE_DIR="${MISE_CACHE_DIR:-$HOME/.cache/mise}"
export GOPATH="${GOPATH:-$HOME/go}"
export GOMODCACHE="${GOMODCACHE:-$HOME/.cache/go/pkg/mod}"
export GOCACHE="${GOCACHE:-$HOME/.cache/go/build}"
export CARGO_HOME="${CARGO_HOME:-$HOME/.cache/cargo}"
export RUSTUP_HOME="${RUSTUP_HOME:-/usr/local/rustup}"

if command -v mise >/dev/null 2>&1; then
	eval "$(MISE_QUIET=1 mise activate bash 2>/dev/null)" || true
fi
