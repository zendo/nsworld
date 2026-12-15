{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  cmake,
  makeBinaryWrapper,
  alsa-lib,
  aws-lc,
  ffmpeg,
  fontconfig,
  freetype,
  libGL,
  libx11,
  libxcb,
  libxkbcommon,
  pipewire,
  sqlite,
  vulkan-loader,
  wayland,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "aulos";
  version = "0.27.0";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "M0Rf30";
    repo = "aulos";
    tag = finalAttrs.version;
    hash = "sha256-VS+TxXMOE9ed2kR4VKt8O8ISm0JT+e5GhW571qer2XQ=";
  };

  cargoHash = "sha256-DmvTNKX/6iKwWAptdhty6y/4wnsT0ESLQicIds34nEo=";

  # Same feature set as the release tarballs: the MPD PipeWire capture in
  # aulos-core plus the lactea renderer in the app.
  buildFeatures = [ "visualizer" ];

  nativeBuildInputs = [
    cmake
    makeBinaryWrapper
    pkg-config
    rustPlatform.bindgenHook
  ];

  buildInputs = [
    alsa-lib
    aws-lc
    fontconfig
    freetype
    libGL
    libx11
    libxcb
    libxkbcommon
    pipewire
    sqlite
    vulkan-loader
    wayland
  ];

  # The converter encodes MP3/AAC/ALAC/Vorbis by running the system `ffmpeg`.
  postInstall = ''
    wrapProgram $out/bin/aulos --suffix PATH : ${lib.makeBinPath [ ffmpeg ]}

    install -Dm644 resources/io.github.m0rf30.aulos.desktop \
      $out/share/applications/io.github.m0rf30.aulos.desktop
    install -Dm644 resources/io.github.m0rf30.aulos.metainfo.xml \
      $out/share/metainfo/io.github.m0rf30.aulos.metainfo.xml
    install -Dm644 resources/icons/hicolor/scalable/apps/io.github.m0rf30.aulos.svg \
      $out/share/icons/hicolor/scalable/apps/io.github.m0rf30.aulos.svg
    install -Dm644 resources/icons/hicolor/symbolic/apps/io.github.m0rf30.aulos-symbolic.svg \
      $out/share/icons/hicolor/symbolic/apps/io.github.m0rf30.aulos-symbolic.svg
  '';

  doCheck = false;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Music player for local libraries, MPD and Subsonic, with podcasts, radio and a MilkDrop visualizer";
    homepage = "https://github.com/M0Rf30/aulos";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
    sourceProvenance = with lib.sourceTypes; [ fromSource ];
    mainProgram = "aulos";
    maintainers = with lib.maintainers; [ ];
  };
})
