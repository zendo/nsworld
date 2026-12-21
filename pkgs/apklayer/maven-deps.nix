# The pinned Java artifacts of deps/deps.lock, laid out as $APKLAYER_DEPS_LOCAL so that
# tools/gen/fetch-dep.py finds every one of them and downloads nothing (deps/meson.build).
#
# deps-sources.json is flatpak/deps-sources.json of the apklayer tree, generated from deps.lock by
# tools/gen/flatpak-sources.py; its hashes are the ones Nix needs too. Copy it from a new tag.
#
# What it does not carry comes from the prebuilts (its docstring): android-all/ is not built, and
# the sdk: entry (android-stub.jar) is in <prebuilts>/common.
{
  lib,
  fetchurl,
  runCommand,
}: let
  sources = builtins.fromJSON (builtins.readFile ./deps-sources.json);

  wanted = builtins.filter (source: source.dest == "flatpak-deps") sources;

  fetch = source: {
    name = source."dest-filename";
    path = fetchurl {inherit (source) url sha256;};
  };

  copy = file: ''cp "${file.path}" "$out/${file.name}"'';

  files = map fetch wanted;
in
  runCommand "apklayer-maven-deps" {} ''
    mkdir -p "$out"
    ${lib.concatMapStringsSep "\n" copy files}
  ''
