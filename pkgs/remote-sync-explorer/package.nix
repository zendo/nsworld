{
  lib,
  rustPlatform,
  buildGoModule,
  fetchFromGitHub,
  makeBinaryWrapper,
  openssh,
  rsync,
  nix-update-script,
}:

let
  version = "0.1.2";

  src = fetchFromGitHub {
    owner = "lutianyu2001";
    repo = "remote-sync-explorer";
    tag = "v${version}";
    hash = "sha256-tTx9Q/jl+BK40Mhm/SA+P62QJC8qMI+Tcy5VpHbnJRI=";
  };

  # build.rs compiles rclone from librse/ with Go unless RSE_LIBRCLONE_DIR
  # points at a prebuilt librclone.a; that keeps the Go modules out of the
  # Rust build's network-less sandbox.
  librclone = buildGoModule {
    pname = "rse-librclone";
    inherit version src;
    __structuredAttrs = true;
    strictDeps = true;

    modRoot = "librse";
    proxyVendor = true;
    vendorHash = "sha256-qG+0IBS+RqE7Kr3yxT3i5ADepRKVNRxf/sq+bc8FxaU=";

    env.CGO_ENABLED = 1;

    buildPhase = ''
      runHook preBuild
      go build -buildmode=c-archive -trimpath -p "$NIX_BUILD_CORES" \
        -ldflags='-buildid= -X github.com/rclone/rclone/fs.VersionSuffix=' \
        -o librclone.a .
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      install -Dm644 librclone.a librclone.h -t $out
      runHook postInstall
    '';

    # Upstream's Go tests need a shell and its own fake ssh, and the Rust
    # integration tests need sshd and real remotes; neither runs in the sandbox.
    doCheck = false;
  };
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "rse";
  inherit version src;
  __structuredAttrs = true;
  strictDeps = true;

  cargoLock.lockFile = "${src}/Cargo.lock";

  # The repository's `.cargo/config.toml` forces an offline `vendor/` tree and
  # is only for upstream's local development setup.
  postPatch = ''
    rm -f .cargo/config.toml
  '';

  env.RSE_LIBRCLONE_DIR = librclone;

  nativeBuildInputs = [ makeBinaryWrapper ];

  # The integration tests need a running sshd and real remotes.
  doCheck = false;

  postInstall = ''
    install -Dm644 man/man1/rse.1 $out/share/man/man1/rse.1
    install -Dm644 man/zh_CN/man1/rse.1 $out/share/man/zh_CN/man1/rse.1
    install -Dm644 README.md LICENSE -t $out/share/doc/rse
  '';

  # rse runs the system ssh and rsync when a transfer can use them.
  postFixup = ''
    wrapProgram $out/bin/rse \
      --prefix PATH : ${lib.makeBinPath [ openssh rsync ]}
  '';

  passthru = {
    # nix-update looks at goModules to refresh librclone's vendorHash.
    goModules = librclone.goModules;
    updateScript = nix-update-script { };
  };

  meta = {
    description = "Dual-pane terminal file manager that transfers with rsync and rclone";
    homepage = "https://github.com/lutianyu2001/remote-sync-explorer";
    downloadPage = "https://github.com/lutianyu2001/remote-sync-explorer/releases";
    changelog = "https://github.com/lutianyu2001/remote-sync-explorer/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.asl20;
    sourceProvenance = with lib.sourceTypes; [ fromSource ];
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "rse";
  };
})
