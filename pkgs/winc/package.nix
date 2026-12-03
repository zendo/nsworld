{
  lib,
  fetchFromGitHub,
  rustPlatform,
  pkg-config,
  makeWrapper,
  fontconfig,
  freetype,
  libx11,
  libxcb,
  libxcursor,
  libxi,
  libxrandr,
  libxkbcommon,
  wayland,
  nix-update-script,
}:

let
  # x11-dl, xkbcommon-dl and the Wayland client load these with dlopen, so
  # nothing in the ELF records them and they need a search path at run time.
  dlopenedLibs = [
    fontconfig
    freetype
    libx11
    libxcb
    libxcursor
    libxi
    libxrandr
    libxkbcommon
    wayland
  ];
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "winc";
  version = "0.2.441";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "DEEIX-AI";
    repo = "Winc";
    tag = "v${finalAttrs.version}";
    hash = "sha256-EV4mD2MQ0NLNKx7HZlrNUfsV++2AEpaMzxy0BwIvRbs=";
  };

  cargoHash = "sha256-E9Wcms4zfVSAVb16XP1kJ+K+6mtBNuYqofM2j5c1hk4=";

  # The editor and the terminal helper it launches beside itself.
  cargoBuildFlags = [
    "-p"
    "winc"
    "-p"
    "winc-pty"
  ];

  nativeBuildInputs = [
    pkg-config
    makeWrapper
  ];

  buildInputs = [
    fontconfig
    freetype
  ];

  postPatch = ''
    # rust-toolchain.toml asks rustup for a toolchain; the build uses nixpkgs'
    # rustc, which is already that version.
    rm rust-toolchain.toml
  '';

  # Upstream's tests drive a real window and a pseudo-terminal.
  doCheck = false;

  postInstall = ''
    install -Dm644 crates/winc-app/assets/icon.svg \
      $out/share/icons/hicolor/scalable/apps/winc.svg

    install -Dm644 release/linux/winc.desktop \
      $out/share/applications/winc.desktop
    install -Dm644 release/linux/winc-url-handler.desktop \
      $out/share/applications/winc-url-handler.desktop

    install -Dm644 release/linux/winc.xml $out/share/mime/packages/winc.xml
    install -Dm644 crates/winc-app/assets/file-icons/project.svg \
      $out/share/icons/hicolor/scalable/mimetypes/application-x-winc-project.svg
  '';

  postFixup = ''
    wrapProgram $out/bin/winc \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath dlopenedLibs}
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Fast, lightweight desktop code editor with its own rendering engine";
    homepage = "https://winc.si";
    downloadPage = "https://github.com/DEEIX-AI/Winc/releases";
    changelog = "https://github.com/DEEIX-AI/Winc/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "winc";
  };
})
