{
  lib,
  rustPlatform,
  fetchFromGitHub,
  adwaita-icon-theme,
  alsa-lib,
  gsettings-desktop-schemas,
  gtk4,
  libpulseaudio,
  pango,
  pkg-config,
  wrapGAppsHook4,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "nsh-music";
  version = "0.1.4";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "richerfu";
    repo = "nsh-music";
    tag = "v${finalAttrs.version}";
    hash = "sha256-tCaXBjyhhFa3aAhlIBY7xtGzfO4CIt1KB4ZTr/ALPew=";
  };

  cargoHash = "sha256-Rp/P0RTcVEz6WobdebXd/8gSUOhF4U2grMwmbH+ewUE=";

  nativeBuildInputs = [
    pkg-config
    # The plugin runtime is QuickJS (quickjs-jit) with the `bindgen` feature,
    # so the build needs libclang and its headers.
    rustPlatform.bindgenHook
    wrapGAppsHook4
  ];

  buildInputs = [
    gtk4 # the Linux backend is GTK 4
    pango # pango + pangocairo pkgconfig (nsh-platform-linux uses both)
    alsa-lib # cpal's alsa-sys
    # The GTK 4 shell picks up its icon theme and GSettings schemas from the
    # wrapper's XDG_DATA_DIRS, not from the binary's RPATH.
    adwaita-icon-theme
    gsettings-desktop-schemas
  ];

  # The suite opens real windows and drives a browser.
  doCheck = false;

  # `sound` (the MPRIS2/Pulse path) is dlopen'd, so the RUNPATH alone is not
  # enough to find it.
  preFixup = ''
    gappsWrapperArgs+=(
      --prefix LD_LIBRARY_PATH : "${
        lib.makeLibraryPath [
          alsa-lib
          libpulseaudio
        ]
      }"
    )
  '';

  postInstall = ''
    install -Dm644 assets/app-icon-linux.svg \
      $out/share/icons/hicolor/scalable/apps/nsh-music.svg
    install -Dm644 ${./nsh-music.desktop} \
      $out/share/applications/nsh-music.desktop

    install -Dm644 LICENSE \
      $out/share/licenses/nsh-music/LICENSE
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Native cross-platform music player with mygo-music plugin support";
    homepage = "https://github.com/richerfu/nsh-music";
    changelog = "https://github.com/richerfu/nsh-music/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.agpl3Only;
    mainProgram = "nsh-music";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
})
