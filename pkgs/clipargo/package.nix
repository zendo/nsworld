{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  wrapGAppsHook4,
  gtk4,
  gtk4-layer-shell,
  coreutils,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "clipargo";
  version = "0.1.2";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "genogenov";
    repo = "clipargo";
    tag = "v${finalAttrs.version}";
    hash = "sha256-lcjJg9+z8KV+3sbO+F5F1xxTQa0xQ4NR2j23nAahQ+Q=";
  };

  cargoHash = "sha256-Kpi9G+lfmPBOxCigQlhoMpE49T8LETeaPpp+JreEfzk=";

  cargoBuildFlags = [
    "-p"
    "clipargod"
    "-p"
    "clipargo-default-gui"
    "-p"
    "clipargo-copy"
    "-p"
    "clipargo-paste"
  ];

  nativeBuildInputs = [
    pkg-config
    wrapGAppsHook4
  ];

  buildInputs = [
    gtk4
    gtk4-layer-shell
  ];

  # Only the popup needs the GTK environment; the other binaries are plain.
  dontWrapGApps = true;
  postFixup = ''
    wrapGApp $out/bin/clipargo-default-gui
  '';

  postInstall = ''
    install -Dm644 -t $out/share/licenses/${finalAttrs.pname} LICENSE-MIT LICENSE-APACHE
    install -Dm644 dist/systemd/clipargod.service -t $out/lib/systemd/user
    substituteInPlace $out/lib/systemd/user/clipargod.service \
      --replace-fail "ExecStart=clipargod" "ExecStart=$out/bin/clipargod" \
      --replace-fail "ExecReload=kill" "ExecReload=${coreutils}/bin/kill"
  '';

  doCheck = false;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Fast, lightweight clipboard manager for Wayland";
    homepage = "https://github.com/genogenov/clipargo";
    changelog = "https://github.com/genogenov/clipargo/releases/tag/v${finalAttrs.version}";
    license = with lib.licenses; [
      mit
      asl20
    ];
    platforms = lib.platforms.linux;
    mainProgram = "clipargod";
  };
})
