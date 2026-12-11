{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  wrapGAppsHook3,
  gtk3,
  webkitgtk_4_1,
  libsoup_3,
  glib,
  glib-networking,
  gdk-pixbuf,
  fontconfig,
  libX11,
  wayland,
  xdg-utils,
  bun,
  nix-update-script,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "magpie";
  version = "0.1.6233";
  __structuredAttrs = true;

  src = fetchurl {
    url = "https://github.com/yetone/magpie/releases/download/v${finalAttrs.version}/magpie-linux-amd64";
    hash = "sha256-DvKuPSTilp+4l0eJhx/fsfxuTqhJjewL408yLn8rBl0=";
  };

  dontUnpack = true;
  dontStrip = true;

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
  ];

  buildInputs = [
    gtk3
    webkitgtk_4_1
    libsoup_3
    glib
    glib-networking
    gdk-pixbuf
    fontconfig
    libX11
    wayland
  ];

  installPhase = ''
    runHook preInstall

    # Keep the binary's original name: WebKit's data directory and the window
    # class follow argv[0].
    install -Dm755 $src $out/libexec/magpie/magpie
    install -Dm644 ${./magpie.svg} $out/share/icons/hicolor/scalable/apps/magpie.svg
    mkdir -p $out/share/applications
    cat > $out/share/applications/magpie.desktop <<DESKTOP
    [Desktop Entry]
    Type=Application
    Name=magpie
    Comment=Pick the model each AI coding agent on your machine uses
    Exec=$out/bin/magpie %u
    Icon=magpie
    StartupWMClass=magpie
    Categories=Development;Utility;
    MimeType=x-scheme-handler/magpie;
    Terminal=false
    DESKTOP

    runHook postInstall
  '';

  # The app writes the wrapper path into its autostart and desktop entries, so
  # it must see the wrapper rather than the patched binary. Plugins run Bun,
  # and a Bun downloaded by magpie would be built for another glibc.
  dontWrapGApps = true;
  postFixup = ''
    makeWrapper $out/libexec/magpie/magpie $out/bin/magpie \
      "''${gappsWrapperArgs[@]}" \
      --set MAGPIE_EXECUTABLE $out/bin/magpie \
      --set-default MAGPIE_BUN ${lib.getExe bun} \
      --suffix PATH : ${lib.makeBinPath [ xdg-utils ]}
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Pick the model each AI coding agent on your machine uses";
    homepage = "https://usemagpie.ai/";
    downloadPage = "https://github.com/yetone/magpie/releases";
    changelog = "https://github.com/yetone/magpie/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "magpie";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
