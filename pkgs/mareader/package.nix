{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  makeDesktopItem,
  copyDesktopItems,
  makeWrapper,
  sqlite,
  zstd,
  oniguruma,
  speechd,
  alsa-lib,

  fontconfig,
  freetype,
  libx11,
  libxcb,
  libxcursor,
  libxi,
  libxrandr,
  libxkbcommon,
  dbus,
  wayland,
  vulkan-loader,
  nix-update-script,
}:
let
  # winit, wgpu, glutin and fontique reach for these with dlopen, so nothing
  # links them and they need a search path at run time.
  dlopenedLibs = [
    fontconfig # fontique
    freetype
    libx11
    libxcb
    libxcursor
    libxi
    libxrandr
    libxkbcommon # winit
    dbus
    wayland
    vulkan-loader # wgpu
  ];
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "mareader";
  version = "0.0.8";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "codewiththiha";
    repo = "mareader";
    tag = "v${finalAttrs.version}";
    hash = "sha256-MR/Vl4VrujTXhOdm5VrIzxOCoHZqULuJ2C6RQ8d7CJg=";
  };

  cargoHash = "sha256-D4MfPWUelCBigrylrHsCbphlT2lJGq24HcpQ7HORxFw=";

  cargoBuildFlags = [
    "-p"
    "mareader"
    "-p"
    "mareader-cli"
  ];

  nativeBuildInputs = [
    pkg-config
    rustPlatform.bindgenHook # speech-dispatcher-sys binds libspeechd headers
    copyDesktopItems
    makeWrapper
  ];

  buildInputs = [
    sqlite
    zstd # parquet and the cefr crate pull in zstd-sys, which links the C library
    oniguruma # nlprule's sentence splitter, through onig_sys
    speechd # the system voices, through libspeechd
    alsa-lib # cpal
  ]
  ++ dlopenedLibs;

  postPatch = ''
    # ai-pool splices the workspace README into its crate docs, but vendoring a
    # git dependency copies only the crate directory, so that file is absent.
    substituteInPlace $cargoDepsCopy/*/ai-pool-0.4.0/src/lib.rs \
      --replace-fail '#![doc = include_str!("../../../README.md")]' ""
  '';

  postInstall = ''
    install -Dm644 apps/mareader/icons/128x128.png \
      $out/share/icons/hicolor/128x128/apps/mareader.png
    install -Dm644 apps/mareader/icons/32x32.png \
      $out/share/icons/hicolor/32x32/apps/mareader.png
  '';

  # Upstream's tests are UI tests: they drive a real wgpu surface through
  # egui_kittest and read fixture book files off the checkout.
  doCheck = false;

  # The dlopened libraries never land in the ELF, so neither the automatic
  # RUNPATH nor nix's patching covers them.
  postFixup = ''
    wrapProgram $out/bin/mareader \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath dlopenedLibs}
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "mareader";
      desktopName = "Mareader";
      comment = "Reader for PDFs and EPUBs";
      exec = "mareader %F";
      icon = "mareader";
      categories = [
        "Office"
        "Viewer"
      ];
      mimeTypes = [
        "application/pdf"
        "application/epub+zip"
        "text/plain"
        "text/markdown"
      ];
      startupWMClass = "mareader";
    })
  ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Reader for PDFs and EPUBs, with a four-pane workspace, notes and read-aloud";
    homepage = "https://mareader.vercel.app";
    downloadPage = "https://github.com/codewiththiha/mareader/releases";
    changelog = "https://github.com/codewiththiha/mareader/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "mareader";
  };
})
