{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  makeWrapper,
  gtk4,
  gtk4-layer-shell,
  fontconfig,
  freetype,
  libxkbcommon,
  wayland,
  vulkan-loader,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "shotori";
  version = "0.23.0";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "shotori-screenshot";
    repo = "shotori";
    tag = "v${finalAttrs.version}";
    hash = "sha256-ZPDFpXZIXE/cJi51yEf/W1Dbtzqsr4etqTXrVOa5j/c=";
  };

  cargoHash = "sha256-m01KWiNi/7jqKiJmfuBAW+SVn2PMhjQhysb1H/YuGSE=";

  # The unit tests need a compositor, display and network.
  doCheck = false;

  nativeBuildInputs = [
    pkg-config
    makeWrapper
  ];

  buildInputs = [
    gtk4
    gtk4-layer-shell
    fontconfig
    freetype
    libxkbcommon
    wayland
  ];

  postInstall = ''
    install -Dm644 assets/shotori.desktop $out/share/applications/shotori.desktop
    install -Dm644 assets/app/shotori.svg \
      $out/share/icons/hicolor/scalable/apps/shotori.svg
    for icon in assets/app/shotori-*.png; do
      size=$(basename "$icon" .png)
      size=''${size#shotori-}
      install -Dm644 "$icon" "$out/share/icons/hicolor/''${size}x''${size}/apps/shotori.png"
    done
    install -Dm644 LICENSE $out/share/licenses/shotori/LICENSE
  '';

  # ash dlopens libvulkan.so.1 at runtime for GPU recording.
  postFixup = ''
    wrapProgram $out/bin/shotori \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ vulkan-loader ]}
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Wayland-native screenshot tool with annotations, pins, long-capture and on-device OCR";
    homepage = "https://shotori.mengh04.top";
    downloadPage = "https://github.com/shotori-screenshot/shotori/releases";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "shotori";
  };
})
