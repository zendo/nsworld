{
  lib,
  stdenvNoCC,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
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
  nspr,
  nss,
  pango,
  systemdLibs,
  xdg-utils,
  yt-dlp,
  ffmpeg-headless,
  nix-update-script,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "motrix";
  version = "2.5.2";
  __structuredAttrs = true;

  src = fetchurl {
    url = "https://github.com/agalwood/Motrix/releases/download/v${finalAttrs.version}/Motrix_${finalAttrs.version}_amd64.deb";
    hash = "sha256-WFbdYjdCdG/x4L4NGQvMROsWoA2Nmr2hDNrNj6OtS/s=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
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
    nspr
    nss
    pango
    systemdLibs
  ];

  # Dlopened at runtime, never linked: libGL/EGL by the GPU process, libnotify
  # for notifications, libsecret for the safeStorage encryption of plugin
  # secrets.
  runtimeDependencies = [
    libGL
    libnotify
    libsecret
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib
    mv opt/Motrix $out/lib/motrix
    cp -a usr/share $out/

    # electron-updater would download a new build into the read-only store;
    # without app-update.yml it reports updates as unsupported instead.
    rm $out/lib/motrix/resources/app-update.yml

    substituteInPlace $out/share/applications/motrix.desktop \
      --replace-fail "/opt/Motrix/motrix" "motrix"

    runHook postInstall
  '';

  dontWrapGApps = true;

  postFixup = ''
    makeWrapper $out/lib/motrix/motrix $out/bin/motrix \
      "''${gappsWrapperArgs[@]}" \
      --prefix PATH : ${
        lib.makeBinPath [
          xdg-utils
          yt-dlp
          ffmpeg-headless
        ]
      } \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations}}"
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Full-featured download manager";
    homepage = "https://motrix.app";
    downloadPage = "https://github.com/agalwood/Motrix/releases";
    changelog = "https://github.com/agalwood/Motrix/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "motrix";
  };
})
