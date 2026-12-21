#!/bin/sh
set -eu

[ $# -ge 1 ] || { echo "usage: flatpak-extract <file.flatpak> [outdir]" >&2; exit 2; }

file=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
out=${2:-$(basename "${file%.flatpak}")-flatpak}

repo=$(mktemp -d)
trap 'rm -rf "$repo"' EXIT

set -x
ostree init --repo="$repo" --mode=archive
ostree static-delta apply-offline --repo="$repo" "$file"
commit=$(find "$repo/objects" -name '*.commit' -print -quit | sed 's|.*/objects/||;s|\.commit$||;s|/||')
ostree checkout --repo="$repo" -U "$commit" "$out"
set +x
echo "All done! flatpak extracted to: $out"
