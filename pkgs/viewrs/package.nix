{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  makeWrapper,
  makeDesktopItem,
  copyDesktopItems,
  fontconfig,
  freetype,
  libx11,
  libxcb,
  libxkbcommon,
  wayland,
  vulkan-loader,
  nix-update-script,
}:

let
  # winit, wgpu and fontique load these with dlopen, so they need a search
  # path at run time.
  dlopenedLibs = [
    fontconfig
    freetype
    libx11
    libxcb
    libxkbcommon
    wayland
    vulkan-loader
  ];
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "viewrs";
  version = "0.3.0";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "pandaJS404";
    repo = "ViewRS";
    tag = "v${finalAttrs.version}";
    hash = "sha256-pUz2ExDElhNrfC1hDPmadbl+5h1zkEkIha1WXS2b1JQ=";
  };

  cargoHash = "sha256-BkWolJqpPf6J2VW3tb843twAZd7icUdXbmP/HNaD6Wk=";

  nativeBuildInputs = [
    pkg-config
    makeWrapper
    copyDesktopItems
  ];

  buildInputs = [
    fontconfig
    freetype
    libx11
    libxcb
    libxkbcommon
    wayland
  ];

  postFixup = ''
    wrapProgram $out/bin/viewrs \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath dlopenedLibs}
  '';

  postInstall = ''
    install -Dm644 assets/icon.png \
      $out/share/icons/hicolor/512x512/apps/viewrs.png
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "viewrs";
      desktopName = "ViewRS";
      comment = "Minimalist GPU-accelerated image viewer";
      exec = "viewrs %f";
      icon = "viewrs";
      categories = [
        "Graphics"
        "Viewer"
        "Photography"
      ];
      mimeTypes = [
        "image/jpeg"
        "image/png"
        "image/webp"
        "image/gif"
        "image/bmp"
        "image/tiff"
        "image/x-icon"
        "image/x-tga"
        "image/x-portable-anymap"
        "image/svg+xml"
        "image/jxl"
        "image/x-canon-cr2"
        "image/x-canon-cr3"
        "image/x-canon-crw"
        "image/x-nikon-nef"
        "image/x-nikon-nrw"
        "image/x-sony-arw"
        "image/x-adobe-dng"
        "image/x-fuji-raf"
        "image/x-olympus-orf"
        "image/x-panasonic-rw2"
        "image/x-pentax-pef"
        "image/x-samsung-srw"
        "image/x-sigma-x3f"
        "image/x-minolta-mrw"
        "image/x-epson-erf"
        "image/x-kodak-kdc"
        "image/x-kodak-dcr"
        "image/x-phaseone-iiq"
        "image/x-hasselblad-3fr"
        "image/x-leica-rwl"
        "image/x-gopro-gpr"
        "image/x-panasonic-raw"
      ];
      startupWMClass = "viewrs";
    })
  ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Minimalist GPU-accelerated image viewer built with Rust and GPUI";
    homepage = "https://github.com/pandaJS404/ViewRS";
    changelog = "https://github.com/pandaJS404/ViewRS/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "viewrs";
  };
})
