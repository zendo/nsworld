{
  lib,
  stdenvNoCC,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  wrapGAppsHook3,
  glib-networking,
  libayatana-appindicator,
  librsvg,
  gtk3,
  libsoup_3,
  webkitgtk_4_1,
  zlib,
  nix-update-script,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "piclite";
  version = "2.2.7";
  __structuredAttrs = true;

  src = fetchurl {
    url = "https://github.com/amiaoapp/PicLite/releases/download/v${finalAttrs.version}/PicLite_${finalAttrs.version}_amd64.deb";
    hash = "sha256-aoU7+72YVF28OhTXt3sCh8pvJaj9bkbw/Wvc2Gv1ZUE=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    wrapGAppsHook3
  ];

  buildInputs = [
    glib-networking # the webview's TLS
    gtk3
    libsoup_3
    webkitgtk_4_1
    zlib
  ];

  runtimeDependencies = [
    # libappindicator-sys dlopens this for the tray icon
    libayatana-appindicator
    librsvg # the webview renders SVG through it
  ];

  installPhase = ''
    runHook preInstall
    cp -a usr/. $out/
    runHook postInstall
  '';

  # Upstream ships the binary stripped already, and its DWARF would not survive
  # the RPATH rewriting that happened above.
  dontStrip = true;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Local-first image and GIF compression workbench";
    homepage = "https://amiaoapp.github.io/PicLite/";
    downloadPage = "https://github.com/amiaoapp/PicLite/releases";
    license = lib.licenses.gpl3Plus;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "piclite";
  };
})
