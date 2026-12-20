#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl jq python3
# Tern's GitHub tags only say a release exists; the archive lives on
# build.stencil.so under its build id, so rewrite version, build id and hashes
# here instead of through nix-update.
set -euo pipefail

dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
json=$(curl -fsSL 'https://build.stencil.so/api/products/tern/latest/linux-x86_64?channel=stable')
version=$(jq -r '.build.version' <<<"$json")
build=$(jq -r '.build.id' <<<"$json")
src_sha=$(jq -r '.file.sha256' <<<"$json")

icon_sha=$(curl -fsSL "https://raw.githubusercontent.com/stencil-hq/tern/v$version/app/tern/assets/icon/tern.svg" |
  sha256sum | cut -d' ' -f1)

to_sri() {
  python3 -c 'import base64, sys; print("sha256-" + base64.b64encode(bytes.fromhex(sys.argv[1])).decode())' "$1"
}

python3 - "$dir/package.nix" "$version" "$build" "$(to_sri "$src_sha")" "$(to_sri "$icon_sha")" <<'PY'
import re
import sys

path, version, build, src_hash, icon_hash = sys.argv[1:]
text = open(path).read()

def sub(pattern, value):
    global text
    text, count = re.subn(pattern, lambda m: m.group(1) + value + m.group(2), text, count=1)
    if count != 1:
        sys.exit(f"could not update {pattern!r} in {path}")

sub(r'(version = ")[^"]*(";)', version)
sub(r'(buildId = ")[^"]*(";)', build)
sub(r'(Tern-\$\{finalAttrs\.version\}-linux-x86_64\.tar\.gz";\n\s*hash = ")[^"]*(";)', src_hash)
sub(r'(icon/tern\.svg";\n\s*hash = ")[^"]*(";)', icon_hash)
open(path, "w").write(text)
PY

echo "tern $version ($build), not built"
