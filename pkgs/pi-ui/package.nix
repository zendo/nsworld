{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchurl,
  bun,
  cacert,
  makeWrapper,
  nix-update-script,
}:

let
  # pi-ui >= 0.85 needs bun >= 1.5 (Promise.allKeyed), nixpkgs is still on 1.4.5.
  bun_1_5 = bun.overrideAttrs {
    version = "1.5.0";
    src = fetchurl {
      url = "https://github.com/oven-sh/bun/releases/download/bun-v1.5.0/bun-linux-x64-baseline.zip";
      hash = "sha256-leV+7L4V1FcLA1O60Onu4zZWyKTlM67oZ3ga2+LacB0=";
    };
  };
in
stdenv.mkDerivation (finalAttrs: {
  pname = "pi-ui";
  version = "0.85.2";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "hyperpuncher";
    repo = "pi-ui";
    tag = "v${finalAttrs.version}";
    hash = "sha256-n63A8ky0+d3FvF/PEN2hjP8A3UMcxLWFs30AJt1uYN0=";
  };

  # bun2nix cannot read this project's lockfile (bun 1.4 writes lockfile v2),
  # so dependencies are resolved by bun itself in a fixed-output derivation.
  # Keeping that a plain FOD rather than a bun2nix-generated cache also keeps
  # `nix-update` usable: it prefetches the hash like any other dependency.
  bunDeps = stdenv.mkDerivation {
    pname = "pi-ui-bun-deps";
    inherit (finalAttrs) version src;

    nativeBuildInputs = [
      bun_1_5
      cacert
    ];

    # The natives in node_modules ship prebuilt; patching them would only make
    # the output depend on the fixup of the day.
    dontFixup = true;

    buildPhase = ''
      runHook preBuild
      # --cpu=*/--os=* pull the optional bindings of every platform, which
      # keeps the hash stable across hosts.
      bun install --frozen-lockfile --no-progress --cpu="*" --os="*"
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      cp -r node_modules $out
      runHook postInstall
    '';

    outputHashMode = "recursive";
    outputHashAlgo = "sha256";
    outputHash = "sha256-Av/AXnaIqV0OnjiWDRC0rWkO5dbwz2WsxBq1fBcWnN8=";
  };

  nativeBuildInputs = [
    bun_1_5
    makeWrapper
  ];

  buildPhase = ''
    runHook preBuild

    # `bun build --compile` embeds the Bun runtime and fails without network,
    # so build the server bundle the npm release uses instead and run it with
    # nixpkgs' bun.
    cp -r ${finalAttrs.bunDeps} node_modules
    bun run assets:build
    bun scripts/build-npm.ts

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/pi-ui
    cp -r dist static package.json $out/share/pi-ui/

    makeWrapper ${lib.getExe bun_1_5} $out/bin/pi-ui \
      --chdir $out/share/pi-ui \
      --add-flags dist/npm/server-main.js

    runHook postInstall
  '';

  # nix-update only knows the npmDeps/pnpmDeps/... attribute names, so the
  # dependency FOD is also exposed as npmDeps: that is where `nix-update
  # --flake pi-ui` looks, and it rewrites the hash in bunDeps.
  passthru.npmDeps = finalAttrs.bunDeps;

  passthru.updateScript = nix-update-script {
    attrPath = "pi-ui";
    # The script runs nix-update on its own; without --flake it would look for
    # a default.nix in the repo root.
    extraArgs = [ "--flake" ];
  };

  meta = {
    description = "Keyboard-first minimal GUI for the pi coding agent";
    homepage = "https://pi-ui.app";
    downloadPage = "https://github.com/hyperpuncher/pi-ui/releases";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "pi-ui";
    platforms = [ "x86_64-linux" ];
  };
})
