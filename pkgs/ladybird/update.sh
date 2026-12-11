#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl nix-update
# The apt repo is the only place the binary .deb (and thus its hash) lives;
# GitHub tags only tell us that a release exists.
set -euo pipefail

version=$(curl -sf https://apt.ladybird.org/dists/resolute/main/binary-amd64/Packages |
  sed -n 's/^Version: \(.*\)-1~ubuntu26\.04$/\1/p' |
  sort -V | sed -n '$p')

if [[ -z $version ]]; then
  echo "could not read any version from the apt index" >&2
  exit 1
fi

exec nix-update -F --version="$version" ladybird
