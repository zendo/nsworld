{
  lib,
  rustPackages_1_100,
  fetchFromGitHub,
  cmake,
  gitMinimal,
  nix-update-script,
}:

let
  inherit (rustPackages_1_100) rustPlatform;
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "concord";
  version = "0.1.0+2";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "concord-net";
    repo = "concord";
    tag = "v${finalAttrs.version}";
    hash = "sha256-aA1KndZnpXFmsSh1CThq13pdcBGmwDy/LfaO+O5UPnc=";
  };

  cargoHash = "sha256-3ZfAajPjzuE/MSh6f+NmDbclInLVYMdppEs8oF7A1B8=";

  # aws-lc-sys and boring-sys build their C libraries from the vendored sources.
  dontCargoUseSystemLibs = true;
  # aws-lc-sys otherwise probes system OpenSSL via pkg-config instead of the vendored source.
  env.AWS_LC_SYS_USE_SYSTEM = "0";

  nativeBuildInputs = [
    cmake
    gitMinimal
    rustPlatform.bindgenHook
  ];

  cargoBuildFlags = [
    "--package"
    "concord-desktop"
  ];

  # crates/tsnet/build.rs needs Go for the optional Tailscale shared library;
  # without Go it only warns and the core is built without it.
  doCheck = false;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Rust proxy core with Clash profiles, MITM and server inbounds";
    homepage = "https://github.com/concord-net/concord";
    changelog = "https://github.com/concord-net/concord/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
    mainProgram = "concord";
  };
})
