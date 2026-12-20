{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  copyDesktopItems,
  makeDesktopItem,
  libgcc,
  alsa-lib,
  libglvnd,
  libpulseaudio,
  libxcb,
  libxkbcommon,
  pam,
  pipewire,
  vulkan-loader,
  wayland,
  webkitgtk_4_1,
}:

let
  icon = fetchurl {
    url = "https://raw.githubusercontent.com/stencil-hq/tern/v1.0.0/app/tern/assets/icon/tern.svg";
    hash = "sha256-7lsfCsQSzWGKK6/GTQEaqNVnokq9e/fh19qyiGNXh4M=";
  };
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "tern";
  version = "1.0.0";
  __structuredAttrs = true;

  # The source build needs a pinned nightly Rust toolchain and a large patched
  # cargo workspace; upstream publishes Linux only through this build service.
  buildId = "20261220-103148-02e75c1";

  src = fetchurl {
    url = "https://build.stencil.so/d/tern/${finalAttrs.buildId}/Tern-${finalAttrs.version}-linux-x86_64.tar.gz";
    hash = "sha256-2TnacVwsRalZentFTJZXa5iWHPOJ9MnLTRVA/LqrlEM=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    copyDesktopItems
  ];

  buildInputs = [
    libgcc.lib
    stdenv.cc.cc.lib
  ];

  # Opened with dlopen() at run time: GPU backends, window systems, audio,
  # screen capture, remote login and the optional WebKit browser engine.
  runtimeDependencies = [
    alsa-lib
    libglvnd
    libpulseaudio
    libxcb
    libxkbcommon
    pam
    pipewire
    vulkan-loader
    wayland
    webkitgtk_4_1
  ];

  # The release binary is already stripped.
  dontStrip = true;

  desktopItems = [
    (makeDesktopItem {
      name = "so.stencil.tern";
      desktopName = "Tern";
      comment = "Terminal with the workspace wired in";
      exec = "tern %U";
      icon = "so.stencil.tern";
      terminal = false;
      categories = [
        "System"
        "TerminalEmulator"
      ];
      startupWMClass = "so.stencil.tern";
      mimeTypes = [ "inode/directory" ];
    })
  ];

  installPhase = ''
    runHook preInstall

    install -Dm755 tern $out/bin/tern
    install -Dm644 LICENSE $out/share/licenses/tern/LICENSE
    install -Dm644 THIRD-PARTY-NOTICES.txt $out/share/licenses/tern/THIRD-PARTY-NOTICES.txt
    install -Dm644 ${icon} $out/share/icons/hicolor/scalable/apps/so.stencil.tern.svg

    runHook postInstall
  '';

  passthru.updateScript = ./update.sh;

  meta = {
    description = "Terminal emulator with the workspace wired in, built on a native Rust UI stack";
    longDescription = ''
      Tern is a multiplexing terminal with a native GPU-rendered UI, persistent
      sessions, built-in blocks (editor, files, git, browser, chat), command
      lenses and a plugin SDK.
    '';
    homepage = "https://github.com/stencil-hq/tern";
    downloadPage = "https://build.stencil.so/tern";
    changelog = "https://github.com/stencil-hq/tern/blob/v${finalAttrs.version}/app/tern/CHANGELOG.md";
    license = lib.licenses.mit;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "tern";
  };
})
