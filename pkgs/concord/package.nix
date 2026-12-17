# https://github.com/HuaDeity/concord-nix/blob/main/pkgs/concord.nix
{
  lib,
  rustPackages_1_100,
  fetchFromGitHub,
  cmake,
  gitMinimal,
  cacert,
  nix-update-script,
}:

let
  inherit (rustPackages_1_100) rustPlatform;
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "concord";
  version = "0.1.0";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "concord-net";
    repo = "concord";
    tag = "v${finalAttrs.version}";
    hash = "sha256-zQQc1UVaRWQ/fGX09xC8D8/mmE8TadL1BFe4RgKwxnA=";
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
    "--locked"
    "--package"
    "concord-desktop"
  ];

  # Upstream ships an empty CA bundle placeholder.
  postPatch = ''
    cp ${cacert}/etc/ssl/certs/ca-bundle.crt assets/ca-certificates.crt
  '';

  # crates/tsnet/build.rs needs Go for the optional Tailscale shared library;
  # without Go it only warns and the core is built without it.
  doCheck = false;

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    "$out/bin/concord" run --help >/dev/null
    runHook postInstallCheck
  '';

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
