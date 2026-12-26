{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  wrapGAppsHook4,
  gtk4,
  webkitgtk_6_0,
  glib,
  glib-networking,
  librsvg,
  gst_all_1,
  nix-update-script,
}:

let
  # The runner loads WebKitGTK and GStreamer at run time (the web player is
  # a browser view), so neither is in its ELF and autoPatchelf cannot see it.
  runtimeLibs = [
    webkitgtk_6_0
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
    gst_all_1.gst-plugins-bad
    gst_all_1.gst-libav
    glib-networking
  ];
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "spotish";
  version = "0.1.10";
  __structuredAttrs = true;
  strictDeps = true;

  # Upstream ships no source build that stays in the sandbox: the NSH CLI
  # builds the app's Cargo workspace as it goes.
  src = fetchurl {
    url = "https://github.com/huacnlee/spotish/releases/download/v${finalAttrs.version}/spotish-${finalAttrs.version}-linux-x86_64.tar.gz";
    hash = "sha256-8IzFS5tTvgtFiy0TISFxmkZX+9jn5PE9K/hoskoGupI=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook4
  ];

  buildInputs = [
    gtk4
    glib
    librsvg
  ];

  dontBuild = true;
  dontConfigure = true;
  dontWrapGApps = false;

  sourceRoot = "Spotish";

  # The runner reads its bundle from `nsh` beside the executable, so the two
  # stay in one directory and `$out/bin/spotish` links to it.
  installPhase = ''
    runHook preInstall

    mkdir -p "$out/lib/spotish" "$out/bin"
    cp -r . "$out/lib/spotish/"
    ln -s "$out/lib/spotish/Spotish" "$out/bin/spotish"

    install -Dm644 dev.huacnlee.spotish.desktop \
      "$out/share/applications/dev.huacnlee.spotish.desktop"
    substituteInPlace "$out/share/applications/dev.huacnlee.spotish.desktop" \
      --replace-fail 'Exec=Spotish' "Exec=$out/bin/spotish"

    install -Dm644 dev.huacnlee.spotish.metainfo.xml \
      "$out/share/metainfo/dev.huacnlee.spotish.metainfo.xml"

    install -Dm644 dev.huacnlee.spotish.png \
      "$out/share/icons/hicolor/512x512/apps/dev.huacnlee.spotish.png"

    runHook postInstall
  '';

  preFixup = ''
    gappsWrapperArgs+=(
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeLibs}"
      --prefix GIO_EXTRA_MODULES : "${glib-networking}/lib/gio/modules"
      --prefix GST_PLUGIN_SYSTEM_PATH_1_0 : "${
        lib.makeSearchPathOutput "lib" "lib/gstreamer-1.0" [
          gst_all_1.gst-plugins-base
          gst_all_1.gst-plugins-good
          gst_all_1.gst-plugins-bad
          gst_all_1.gst-libav
        ]
      }"
    )
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Native Spotify client that drives Spotify's web player in a headless browser";
    homepage = "https://github.com/huacnlee/spotish";
    downloadPage = "https://github.com/huacnlee/spotish/releases";
    license = lib.licenses.asl20;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "spotish";
    platforms = [ "x86_64-linux" ];
  };
})
