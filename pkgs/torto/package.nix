{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  makeWrapper,
  sqlite,
  dbus,
  fontconfig,
  libGL,
  libx11,
  libxcb,
  libxcursor,
  libxi,
  libxkbcommon,
  libxrandr,
  vulkan-loader,
  wayland,
  xdg-utils,
  zenity,
  nix-update-script,
}:

let
  runtimeLibs = [
    dbus
    fontconfig
    libGL
    libx11
    libxcb
    libxcursor
    libxi
    libxkbcommon
    libxrandr
    vulkan-loader
    wayland
  ];
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "torto";
  version = "0.12.1";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "TortoTech";
    repo = "torto";
    tag = "v${finalAttrs.version}";
    hash = "sha256-GlFN24VE8vF45Y3ock5GBZENxa7WoVChqqdCLdjZKBc=";
  };

  cargoHash = "sha256-NecAleOZ2PiqUIy0LX5cb/eUbcc637fHkqZH03MCWyE=";

  nativeBuildInputs = [
    pkg-config
    makeWrapper
  ];

  buildInputs = runtimeLibs ++ [ sqlite ];

  cargoBuildFlags = [
    "-p"
    "rebook-desktop"
    "--bin"
    "torto"
  ];

  # The tests need displays, Vulkan and network.
  doCheck = false;

  # winit, wgpu and the file picker load these shared objects with dlopen.
  postFixup = ''
    wrapProgram $out/bin/torto \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs} \
      --suffix PATH : ${
        lib.makeBinPath [
          xdg-utils
          zenity
        ]
      }
  '';

  postInstall = ''
    install -Dm644 assets/linux/org.tortotech.torto.desktop \
      $out/share/applications/org.tortotech.torto.desktop
    install -Dm644 assets/linux/org.tortotech.torto.metainfo.xml \
      $out/share/metainfo/org.tortotech.torto.metainfo.xml
    for size in 16 24 32 48 64 128 256; do
      install -Dm644 assets/windows/torto-$size.png \
        $out/share/icons/hicolor/''${size}x''${size}/apps/org.tortotech.torto.png
    done
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Native e-book reader with notes and highlights";
    homepage = "https://github.com/TortoTech/torto";
    changelog = "https://github.com/TortoTech/torto/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.agpl3Only;
    mainProgram = "torto";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
})
