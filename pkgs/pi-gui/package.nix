{
  lib,
  stdenvNoCC,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeShellWrapper,
  wrapGAppsHook3,
  alsa-lib,
  at-spi2-core,
  cairo,
  cups,
  dbus,
  expat,
  glib,
  gtk3,
  libGL,
  libgbm,
  libnotify,
  libsecret,
  libx11,
  libxcb,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxkbcommon,
  libxrandr,
  libuuid,
  libXScrnSaver,
  libXtst,
  nspr,
  nss,
  pango,
  systemdLibs,
  xdg-utils,
  nix-update-script,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "pi-gui";
  version = "1.0.1";
  __structuredAttrs = true;

  src = fetchurl {
    url = "https://github.com/minghinmatthewlam/pi-gui/releases/download/v${finalAttrs.version}/pi-gui_${finalAttrs.version}_amd64.deb";
    hash = "sha256-QRago7xzo9CHLNtVb4YL4roqZA9Jkc8yfndE4dHxF7E=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeShellWrapper
    # The binary wrapper cannot expand $NIXOS_OZONE_WL at launch.
    (wrapGAppsHook3.override { makeWrapper = makeShellWrapper; })
  ];

  buildInputs = [
    alsa-lib
    at-spi2-core
    cairo
    cups
    dbus
    expat
    glib
    gtk3
    libgbm
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxkbcommon
    libxrandr
    libuuid
    libXScrnSaver
    libXtst
    nspr
    nss
    pango
    systemdLibs
  ];

  # Dlopened at runtime, never linked: libGL/EGL by the GPU process, libnotify
  # for notifications, libsecret for the safeStorage encryption of secrets.
  runtimeLibs = [
    libGL
    libnotify
    libsecret
    libXScrnSaver
    libXtst
  ];

  runtimeDependencies = finalAttrs.runtimeLibs;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib
    mv opt/pi-gui $out/lib/pi-gui
    cp -a usr/share $out/

    # electron-updater would download a new build into the read-only store;
    # without app-update.yml it reports updates as unsupported instead.
    rm $out/lib/pi-gui/resources/app-update.yml

    substituteInPlace $out/share/applications/pi-gui.desktop \
      --replace-fail "/opt/pi-gui/pi-gui" "pi-gui"

    runHook postInstall
  '';

  dontStrip = true;

  dontWrapGApps = true;

  postFixup = ''
    makeWrapper $out/lib/pi-gui/pi-gui $out/bin/pi-gui \
      "''${gappsWrapperArgs[@]}" \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath finalAttrs.runtimeLibs} \
      --prefix PATH : ${lib.makeBinPath [ xdg-utils ]} \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations}}"
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Codex-style desktop app for the pi coding agent";
    homepage = "https://github.com/minghinmatthewlam/pi-gui";
    downloadPage = "https://github.com/minghinmatthewlam/pi-gui/releases";
    changelog = "https://github.com/minghinmatthewlam/pi-gui/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "pi-gui";
  };
})
