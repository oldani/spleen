#!/bin/sh
set -eu

version=0.1.0
repo=https://github.com/oldani/spleen.git
bin="${SPLEEN_INSTALL:-$HOME/.local/bin}"

if ! command -v blood >/dev/null; then
  echo "Spleen needs Blood. Install it first: https://github.com/anomalyco/blood" >&2
  exit 1
fi

src=$(mktemp -d)
trap 'rm -rf "$src"' EXIT

git -c advice.detachedHead=false clone --quiet --depth 1 --branch "v$version" "$repo" "$src"
mkdir -p "$bin"
(cd "$src" && blood build spleen_cli.main -o "$bin/spleen")

echo "Installed spleen $version to $bin/spleen"
case ":$PATH:" in
  *":$bin:"*) ;;
  *) echo "Add it to your PATH: export PATH=\"$bin:\$PATH\"" ;;
esac
