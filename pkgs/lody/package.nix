{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  wrapGAppsHook3,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  atk,
  cairo,
  cups,
  dbus,
  expat,
  glib,
  gtk3,
  libgbm,
  libx11,
  libxcb,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxrandr,
  libxkbcommon,
  libXScrnSaver,
  libxtst,
  nspr,
  nss,
  pango,
  systemdLibs,
  libGL,
  libpulseaudio,
  libsecret,
  libva,
  libnotify,
  xdg-utils,
  nix-update-script,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lody";
  version = "0.124.0";
  __structuredAttrs = true;

  src = fetchurl {
    url = "https://github.com/LodyAI/Lody/releases/download/lody-electron-v${finalAttrs.version}/Lody-${finalAttrs.version}-amd64.deb";
    hash = "sha256-8Kw6JCjhu3csGkbQAf3fGzJ/gLAHml6r+/G4NhHX1SI=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
  ];

  buildInputs = [
    alsa-lib
    at-spi2-atk
    at-spi2-core
    atk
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
    libxrandr
    libxkbcommon
    libXScrnSaver
    libxtst
    nspr
    nss
    pango
    systemdLibs
    stdenv.cc.cc.lib
  ];

  # Dlopened at runtime, never linked: libGL by the GPU process, libnotify for
  # notifications, libsecret for the safeStorage encryption, PulseAudio and
  # VA-API by Chromium.
  runtimeDependencies = [
    libGL
    libnotify
    libpulseaudio
    libsecret
    (lib.getLib libva)
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib
    mv opt/Lody $out/lib/lody
    cp -a usr/share $out/

    # electron-updater would download a new build into the read-only store.
    rm $out/lib/lody/resources/app-update.yml

    substituteInPlace $out/share/applications/ai.lody.desktop.desktop \
      --replace-fail "/opt/Lody/lodyDesktop" "lodyDesktop"

    runHook postInstall
  '';

  dontStrip = true;
  dontWrapGApps = true;

  postFixup = ''
    makeWrapper $out/lib/lody/lodyDesktop $out/bin/lodyDesktop \
      "''${gappsWrapperArgs[@]}" \
      --prefix PATH : ${lib.makeBinPath [ xdg-utils ]} \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations}}"
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--use-github-releases"
      "--version-regex"
      "lody-electron-v(.*)"
    ];
  };

  meta = {
    description = "Lody desktop AI coding assistant";
    homepage = "https://lody.ai";
    downloadPage = "https://github.com/LodyAI/Lody/releases";
    changelog = "https://github.com/LodyAI/Lody/releases/tag/lody-electron-v${finalAttrs.version}";
    license = lib.licenses.unfreeRedistributable;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "lodyDesktop";
  };
})
