#!/usr/bin/env bash
# Register a layer's mise.toml tools in the system mise config and install
# them system-wide.
#
#   mise-install.sh <dir containing mise.toml>
#
# /usr/local/share/mise survives the runtime /sandbox volume, and mise
# activate resolves the tools from the system config at runtime. Requires the
# mise binary from the mise layer.
set -euo pipefail

config_dir="${1:?usage: mise-install.sh <dir containing mise.toml>}"
config_file="${config_dir}/mise.toml"
system_config="${MISE_SYSTEM_CONFIG_FILE:-/etc/mise/config.toml}"

export MISE_YES=1
export MISE_CACHE_DIR="${MISE_CACHE_DIR:-/tmp/mise-cache}"

mkdir -p "$(dirname "$system_config")"
touch "$system_config"
while IFS=$'\t' read -r key value; do
	[ -n "$key" ] || continue
	mise config set --file "$system_config" "tools.\"${key}\"" "$value"
done < <(
	mise config get --file "$config_file" tools |
		awk -F' = ' '{k=$1; v=$2; gsub(/^"|"$/, "", k); gsub(/^"|"$/, "", v); print k "\t" v}'
)

mise install --system
rm -rf "$config_dir" "$MISE_CACHE_DIR"
