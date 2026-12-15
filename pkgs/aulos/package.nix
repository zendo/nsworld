{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  gcc,
  alsa-lib,
  fontconfig,
  freetype,
  libGL,
  libxcb,
  libxkbcommon,
  pipewire,
  vulkan-loader,
  wayland,
  nix-update-script,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "aulos";
  version = "0.27.0";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchurl {
    url = "https://github.com/M0Rf30/aulos/releases/download/${finalAttrs.version}/aulos-${finalAttrs.version}-x86_64-unknown-linux-gnu.tar.gz";
    hash = "sha256-dhGmYTghgP9n8FLwCJhXkKjZNxsIKZZ1BRUjUT6MF0Q=";
  };

  nativeBuildInputs = [ autoPatchelfHook ];

  buildInputs = [
    alsa-lib
    fontconfig
    freetype
    gcc.cc.lib
    libxcb
    libxkbcommon
    pipewire
  ];

  # wgpu and the Wayland client are dlopened, so they never show up in the
  # ELF's NEEDED list; autoPatchelfHook only adds rpath entries for libs it
  # found there.
  runtimeDependencies = [
    libGL
    vulkan-loader
    wayland
  ];

  installPhase = ''
    runHook preInstall

    install -Dm755 aulos $out/bin/aulos

    install -Dm644 resources/io.github.m0rf30.aulos.desktop \
      $out/share/applications/io.github.m0rf30.aulos.desktop
    install -Dm644 resources/io.github.m0rf30.aulos.metainfo.xml \
      $out/share/metainfo/io.github.m0rf30.aulos.metainfo.xml
    install -Dm644 resources/icons/hicolor/scalable/apps/io.github.m0rf30.aulos.svg \
      $out/share/icons/hicolor/scalable/apps/io.github.m0rf30.aulos.svg
    install -Dm644 resources/icons/hicolor/symbolic/apps/io.github.m0rf30.aulos-symbolic.svg \
      $out/share/icons/hicolor/symbolic/apps/io.github.m0rf30.aulos-symbolic.svg

    runHook postInstall
  '';

  # The upstream binary is already stripped of nothing we can rebuild, and
  # its DWARF would not survive autoPatchelfHook's RPATH rewriting.
  dontStrip = true;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Music player for local libraries, MPD and Subsonic, with podcasts, radio and a MilkDrop visualizer";
    homepage = "https://github.com/M0Rf30/aulos";
    downloadPage = "https://github.com/M0Rf30/aulos/releases";
    changelog = "https://github.com/M0Rf30/aulos/releases/tag/${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "aulos";
    maintainers = with lib.maintainers; [ ];
  };
})
