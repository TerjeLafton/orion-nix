#!/usr/bin/env bash
# Re-pin flake.nix to the current Orion.jar and bump the cosmetic version.
set -euo pipefail

cd "$(dirname "$(readlink -f "$0")")"
flake=flake.nix

url=$(sed -n 's|^[[:space:]]*url = "\(https:[^"]*Orion\.jar\)";|\1|p' "$flake" | head -n1)
[ -n "$url" ] || { echo "update: no Orion.jar url found in $flake" >&2; exit 1; }

echo "fetching $url"
json=$(nix store prefetch-file --json "$url")
new_hash=$(sed -n 's|.*"hash"[[:space:]]*:[[:space:]]*"\([^"]*\)".*|\1|p' <<<"$json")
[ -n "$new_hash" ] || { echo "update: could not read hash from prefetch output" >&2; exit 1; }

last_modified=$(curl -sIL --max-time 30 "$url" | sed -n 's|^[Ll]ast-[Mm]odified: ||p' | tail -n1 | tr -d '\r')
if [ -n "$last_modified" ]; then
  new_version=$(date -u -d "$last_modified" +%F)
else
  new_version=$(date -u +%F)
fi

old_hash=$(sed -n 's|^[[:space:]]*hash = "\([^"]*\)";|\1|p' "$flake" | head -n1)
[ -n "$old_hash" ] || { echo "update: no hash found in $flake" >&2; exit 1; }

if [ "$old_hash" = "$new_hash" ]; then
  echo "launcher unchanged ($new_hash)"
  exit 0
fi

sed -i "s|hash = \"$old_hash\";|hash = \"$new_hash\";|" "$flake"
sed -i "s|version = \"[0-9-]*\";|version = \"$new_version\";|" "$flake"

echo "updated:"
echo "  hash    $old_hash -> $new_hash"
echo "  version $new_version"
echo
echo "run 'nix build .#' to verify."
