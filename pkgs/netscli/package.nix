{
  lib,
  rustPlatform,
  fetchFromGitHub,
  installShellFiles,
  pkg-config,
  sqlite,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "netscli";
  version = "0.3.5";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "fstubner";
    repo = "netscli";
    tag = "v${finalAttrs.version}";
    hash = "sha256-rAUQYatiUWJuOOxg5quQlLhvIH5aXkryMRMBn8B/IvM=";
  };

  cargoHash = "sha256-hJVi+k1BS3a+Ogm8o9UMUWjVJ1ykE5bX81sN6AkQh0Q=";

  buildInputs = [ sqlite ];

  nativeBuildInputs = [
    installShellFiles
    pkg-config
  ];

  cargoBuildFlags = [
    "--package"
    "netscli"
  ];

  # Same reason: `cargo test` walks the whole workspace and would build the GUI.
  doCheck = false;

  postInstall = ''
    installShellCompletion --cmd netscli \
      --bash <($out/bin/netscli completions bash) \
      --fish <($out/bin/netscli completions fish) \
      --zsh <($out/bin/netscli completions zsh)

    $out/bin/netscli man | gzip -9 > netscli.1.gz
    installManPage netscli.1.gz

    install -Dm644 LICENSE $out/share/doc/netscli/LICENSE
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Interactive TUI and CLI for network discovery, scanning, and diagnostics";
    homepage = "https://netscli.com";
    downloadPage = "https://github.com/fstubner/netscli/releases";
    changelog = "https://github.com/fstubner/netscli/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ zendo ];
    platforms = lib.platforms.linux;
    mainProgram = "netscli";
  };
})
