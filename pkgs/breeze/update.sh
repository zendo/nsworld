#!/usr/bin/env bash
# Updates breeze: version, src hash and windcore's cargoHash via nix-update,
# then regenerates pubspec.lock.json, the gitHashes block and the plugin bundle
# pins. Like nix-update, it only fetches and rewrites files; build the result
# yourself with `nix build .#breeze`.
#
# Run it as `./update.sh`, or through nix-update, which is what
# `passthru.updateScript` is for:
#   nix-update --flake --use-update-script breeze
# (plain `nix-update breeze` ignores the script and only bumps version + src.)
#
# Needs nix-update, jq, yq and nix-prefetch-git on PATH:
#   nix shell nixpkgs#nix-update nixpkgs#yq nixpkgs#nix-prefetch-git
set -euo pipefail

# nix-update runs this from the repository root, but executes a read-only copy
# in the store, so ask git for the checkout and only fall back to the script's
# own location.
pkgDir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd "$(git rev-parse --show-toplevel 2>/dev/null || echo "$pkgDir/../..")"
pkgDir=$PWD/pkgs/breeze

# `nix-update -u` runs this inside `nix develop` of the package's build inputs,
# which ships flutter's python yq and no jq/nix-prefetch-git, so re-exec with
# the tools we need when they are missing or not mikefarah's yq.
tools_ok() {
  command -v nix-update >/dev/null &&
    command -v jq >/dev/null &&
    command -v nix-prefetch-git >/dev/null &&
    command -v yq >/dev/null &&
    yq --version 2>/dev/null | grep -q mikefarah
}
if ! tools_ok; then
  exec nix shell nixpkgs#nix-update nixpkgs#jq nixpkgs#yq-go nixpkgs#nix-prefetch-git \
    -c bash "${BASH_SOURCE[0]}" "$@"
fi

# --subpackage reaches the nested windcore derivation through passthru and
# updates its cargoHash; version and src hash are updated as usual. Upstream
# also tags non-app releases (jsdelivr_*, custom-issue-*), hence the regex.
nix-update --flake --version-regex 'v([0-9]+\.[0-9]+\.[0-9]+)' \
  --subpackage windcore breeze "$@"
version=$(nix eval --raw .#breeze.version)

# flutter.buildFlutterApplication imports this file, so refresh it from the tag.
lock=$(mktemp)
curl -fsSL \
  "https://raw.githubusercontent.com/breeze-project-org/Breeze/v$version/pubspec.lock" |
  yq -o=json >"$lock"
mv "$lock" "$pkgDir/pubspec.lock.json"

# pub2nix wants a hash per git dependency in the lock; rewrite the block whole.
hashes=()
while IFS=$'\t' read -r name url rev; do
  hash=$(nix-prefetch-git --url "$url" --rev "$rev" 2>/dev/null | jq -r .hash)
  hashes+=("    $name = \"$hash\";")
done < <(jq -r '.packages | to_entries[] | select(.value.source == "git")
        | [.key, .value.description.url, .value.description["resolved-ref"]]
        | @tsv' "$pkgDir/pubspec.lock.json")

python3 - "$pkgDir/package.nix" "${hashes[@]}" <<'PY'
import re
import sys

path, entries = sys.argv[1], sys.argv[2:]
text = open(path).read()
block = "  gitHashes = {\n" + "".join(entry + "\n" for entry in entries) + "  };"
text, count = re.subn(r"  gitHashes = \{\n(?:.*\n)*?  \};", block, text, count=1)
if count != 1:
    sys.exit("could not find the gitHashes block in " + path)
open(path, "w").write(text)
PY

# pluginBundles are plain npm packages pinned by version and hash; follow the
# registry's latest. Bundles that upstream adds, renames or drops in
# rust/build.rs still have to be handled by hand.
for name in breeze-plugin-jm-comic breeze-plugin-bika-comic; do
  pinned=$(sed -n "s|.*npm/$name@\([0-9][^/]*\)/.*|\1|p" "$pkgDir/package.nix")
  latest=$(curl -fsSL "https://registry.npmjs.org/$name" | jq -r '."dist-tags".latest')
  if [ -n "$pinned" ] && [ "$pinned" = "$latest" ]; then
    continue
  fi
  hash=$(nix store prefetch-file --json \
    "https://cdn.jsdelivr.net/npm/$name@$latest/dist/$name.bundle.cjs" | jq -r .hash)
  python3 - "$pkgDir/package.nix" "$name" "$pinned" "$latest" "$hash" <<'PY'
import re
import sys

path, name, old, new, hash = sys.argv[1:6]
text = open(path).read()
pattern = re.compile(
    r"(npm/" + re.escape(name) + r"@)" + re.escape(old)
    + r'(/dist/[^"]*";\s*\n\s*hash = ")[^"]*(")'
)
text, count = pattern.subn(
    lambda match: match.group(1) + new + match.group(2) + hash + match.group(3),
    text,
    count=1,
)
if count != 1:
    sys.exit(f"could not update {name} in {path}")
open(path, "w").write(text)
PY
done

echo "breeze $version, not built"
