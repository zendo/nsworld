{
  lib,
  stdenvNoCC,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  wrapGAppsHook3,
  gst_all_1,
  gtk3,
  libsoup_3,
  libx11,
  libxi,
  webkitgtk_4_1,
  nix-update-script,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "openidea";
  version = "0.1.60";
  __structuredAttrs = true;

  src = fetchurl {
    url = "https://github.com/l0ng-ai/openidea/releases/download/v${finalAttrs.version}/OpenIDEA_${finalAttrs.version}_amd64.deb";
    hash = "sha256-ebnqLC7Rrx2hamazeKoMg6f63rY+hufUcmEOlPyfBqE=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
  ];

  buildInputs = [
    gtk3
    libsoup_3
    webkitgtk_4_1
    # The bundled gstreamer source element for Tauri's asset:// scheme.
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
  ];

  # dlopened by the winit/x11 backend, never linked.
  runtimeDependencies = [
    libx11
    libxi
  ];

  installPhase = ''
    runHook preInstall

    # $out/bin/openidea is the wrapper from postFixup, so the real binary is
    # kept out of bin/.
    mkdir -p $out/lib/openidea
    mv usr/bin/openidea $out/lib/openidea/

    # Upstream ships the plugin as /usr/lib/OpenIDEA/gstreamer-1.0, a directory
    # gstreamer never searches on NixOS; the wrapper points GST_PLUGIN_PATH
    # here.
    mv usr/lib/OpenIDEA $out/lib/

    cp -a usr/share $out/

    runHook postInstall
  '';

  # Upstream ships the binary with a full symbol table (~47 MB); the default
  # stripDebugList only removes debug info, which this release build has none of.
  stripAllList = [ "lib" ];

  dontWrapGApps = true;

  postFixup = ''
    makeWrapper $out/lib/openidea/openidea $out/bin/openidea \
      "''${gappsWrapperArgs[@]}" \
      --suffix GST_PLUGIN_PATH : $out/lib/OpenIDEA/gstreamer-1.0
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Open-source IDE inspired by IntelliJ IDEA";
    homepage = "https://github.com/l0ng-ai/openidea";
    downloadPage = "https://github.com/l0ng-ai/openidea/releases";
    changelog = "https://github.com/l0ng-ai/openidea/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.asl20;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "openidea";
  };
})
