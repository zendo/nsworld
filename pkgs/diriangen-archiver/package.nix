{
  lib,
  stdenv,
  rustPlatform,
  fetchFromGitHub,
  makeWrapper,
  vulkan-loader,
  libglvnd,
  wayland,
  libxkbcommon,
  libx11,
  libxcb,
  libxcursor,
  libxrandr,
  libxi,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "diriangen-archiver";
  version = "0.1.0";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "Walter-Synapse";
    repo = "DiriangenArchiver";
    tag = "v${finalAttrs.version}";
    hash = "sha256-uO7VfjocN9y4X6J14Vt9Pt0rwyTEC3gsbfzOyZeT1mg=";
  };

  # Upstream ignores Cargo.lock, so keep a generated one next to this file.
  cargoLock.lockFile = ./Cargo.lock;
  postPatch = ''
    cp ${./Cargo.lock} Cargo.lock
  '';

  nativeBuildInputs = [ makeWrapper ];

  # The workspace tests need real archive fixtures and a display.
  doCheck = false;

  postInstall = ''
    install -Dm644 packaging/linux/diriangen-archiver.desktop \
      $out/share/applications/diriangen-archiver.desktop
    install -Dm644 packaging/linux/dolphin/diriangen-archiver-servicemenu.desktop \
      $out/share/kio/servicemenus/diriangen-archiver-servicemenu.desktop
    install -Dm644 assets/diriangen-icon.svg \
      $out/share/icons/hicolor/scalable/apps/diriangen-archiver.svg
    install -Dm644 assets/diriangen-icon.png \
      $out/share/icons/hicolor/256x256/apps/diriangen-archiver.png
    install -Dm644 LICENSE-MIT $out/share/licenses/diriangen-archiver/LICENSE
  '';

  # iced loads the window and GPU backends at run time, not through RPATH.
  postFixup = ''
    wrapProgram $out/bin/diriangen-gui \
      --prefix LD_LIBRARY_PATH : "/run/opengl-driver/lib:${
        lib.makeLibraryPath [
          vulkan-loader
          libglvnd
          wayland
          libxkbcommon
          libx11
          libxcb
          libxcursor
          libxrandr
          libxi
        ]
      }"
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "100% pure-Rust archive manager with a desktop GUI and a CLI";
    homepage = "https://github.com/Walter-Synapse/DiriangenArchiver";
    downloadPage = "https://github.com/Walter-Synapse/DiriangenArchiver/releases";
    changelog = "https://github.com/Walter-Synapse/DiriangenArchiver/releases/tag/v${finalAttrs.version}";
    license = with lib.licenses; [
      mit
      asl20
    ];
    sourceProvenance = with lib.sourceTypes; [ fromSource ];
    platforms = lib.platforms.linux;
    mainProgram = "diriangen-gui";
  };
})
