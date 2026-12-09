{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  oniguruma,
  zstd,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "nsh";
  version = "0.9.0";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "longbridge";
    repo = "nsh";
    tag = "v${finalAttrs.version}";
    hash = "sha256-w/F5uPFdvq3/yNc+dQtSG95VCeXGhtLRjYFzjmuX7YI=";
  };

  cargoHash = "sha256-kSGkn8pUYI0WggwRBn33tGn94SnCVJFHNCJ2WWdj+As=";

  # The workspace's default member is `crates/xtask` (`cargo run` runs the
  # gallery); only the CLI is this package's.
  cargoBuildFlags = [
    "--package"
    "nsh-cli"
  ];
  cargoInstallFlags = [
    "--package"
    "nsh-cli"
  ];

  nativeBuildInputs = [
    pkg-config
    rustPlatform.bindgenHook # QuickJS (quickjs-sys) binds C with libclang
  ];

  buildInputs = [
    oniguruma # onig_sys (syntect, the highlighter)
    zstd # zstd-sys (the update packages' archives)
  ];

  # The suite needs nshm from crates.io, a browser and a display.
  doCheck = false;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Build, run and package Native Shell (NSH) apps";
    homepage = "https://nsh.dev";
    license = lib.licenses.asl20;
    mainProgram = "nsh";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
})
