{
  lib,
  stdenv,
  fetchurl,
  nix-update-script,
  autoPatchelfHook,
  makeShellWrapper,
  wrapGAppsHook3,
  alsa-lib,
  atk,
  at-spi2-atk,
  at-spi2-core,
  cairo,
  cups,
  dbus,
  expat,
  gdk-pixbuf,
  glib,
  gtk3,
  gtk4,
  libX11,
  libXcomposite,
  libXdamage,
  libXext,
  libXfixes,
  libXrandr,
  libdrm,
  libgbm,
  libGL,
  libkrb5,
  libpulseaudio,
  libva,
  libxcb,
  libxkbcommon,
  mesa,
  nspr,
  nss,
  pango,
  pipewire,
  qt6,
  systemdLibs,
  vulkan-loader,
  wayland,
  xdg-utils,
  widevine-cdm,
  commandLineArgs ? "",
  withWidevine ? false,
}:

let
  # Libraries Chromium loads at runtime rather than recording in DT_NEEDED.
  runtimeLibPath = lib.makeLibraryPath [
    gtk3
    gtk4
    libGL
    libdrm
    libkrb5
    libpulseaudio
    libva
    mesa
    pipewire
    systemdLibs
    vulkan-loader
    wayland
  ];

  commandLineFlags = lib.optionalString (commandLineArgs != "") ''
    --add-flags ${lib.escapeShellArg commandLineArgs}
  '';

  widevineLink = lib.optionalString withWidevine ''
    ln -s ${widevine-cdm}/share/google/chrome/WidevineCdm \
      $out/libexec/helium/WidevineCdm
  '';
in
stdenv.mkDerivation (finalAttrs: {
  pname = "helium";
  version = "0.23.1.1";
  __structuredAttrs = true;

  src = fetchurl {
    url = "https://github.com/imputnet/helium-linux/releases/download/${finalAttrs.version}/helium-${finalAttrs.version}-x86_64_linux.tar.xz";
    hash = "sha256-LCA5bPq+nVVFA/bHVLfWRuAV2fJgeAsJVl79h2xsV50=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    makeShellWrapper
    # The binary wrapper cannot expand $NIXOS_OZONE_WL at launch.
    (wrapGAppsHook3.override { makeWrapper = makeShellWrapper; })
  ];

  buildInputs = [
    stdenv.cc.cc.lib
    alsa-lib
    atk
    at-spi2-atk
    at-spi2-core
    cairo
    cups
    dbus
    expat
    gdk-pixbuf
    glib
    gtk3
    libX11
    libXcomposite
    libXdamage
    libXext
    libXfixes
    libXrandr
    libdrm
    libgbm
    libxcb
    libxkbcommon
    nspr
    nss
    pango
    qt6.qtbase
    systemdLibs
  ];

  autoPatchelfIgnoreMissingDeps = [
    "libQt5Core.so.5"
    "libQt5Gui.so.5"
    "libQt5Widgets.so.5"
  ];

  dontConfigure = true;
  dontBuild = true;
  dontWrapGApps = true;
  dontWrapQtApps = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/libexec/helium
    cp -a . $out/libexec/helium/
    chmod -R u+w $out/libexec/helium

    # Qt WebEngine is unmaintained; keep the Qt 6 shim working via qt6.qtbase.
    rm $out/libexec/helium/libqt5_shim.so

    substituteInPlace $out/libexec/helium/helium-wrapper \
      --replace-fail 'CHROME_VERSION_EXTRA="custom"' 'CHROME_VERSION_EXTRA="nixos"'

    ${widevineLink}

    mkdir -p $out/share/applications $out/share/pixmaps
    cp $out/libexec/helium/helium.desktop $out/share/applications/
    cp $out/libexec/helium/product_logo_256.png $out/share/pixmaps/helium.png

    runHook postInstall
  '';

  preFixup = ''
    gappsWrapperArgs+=(
      --prefix LD_LIBRARY_PATH : ${runtimeLibPath}
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true}}"
      ${commandLineFlags}
      --suffix PATH : ${xdg-utils}/bin
    )

    makeWrapper $out/libexec/helium/helium-wrapper $out/bin/helium "''${gappsWrapperArgs[@]}"
    makeWrapper $out/libexec/helium/chromedriver $out/bin/chromedriver \
      --prefix LD_LIBRARY_PATH : ${runtimeLibPath}
    ln -s helium $out/bin/chrome
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    $out/bin/helium --version
    $out/bin/chromedriver --version
    runHook postInstallCheck
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "A private, fast, and honest web browser";
    homepage = "https://github.com/imputnet/helium";
    downloadPage = "https://github.com/imputnet/helium-linux/releases";
    license =
      if withWidevine then
        lib.licenses.unfree
      else
        with lib.licenses;
        [
          bsd3
          gpl3Only
        ];
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    maintainers = with lib.maintainers; [ ];
    mainProgram = "helium";
  };
})
