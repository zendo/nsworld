{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  appimageTools,
  autoPatchelfHook,
  makeShellWrapper,
  wrapGAppsHook3,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  cairo,
  cups,
  dbus,
  expat,
  glib,
  gtk3,
  libGL,
  libX11,
  libXcomposite,
  libXdamage,
  libXext,
  libXfixes,
  libXrandr,
  libdrm,
  libgbm,
  libnotify,
  libpulseaudio,
  libsecret,
  libva,
  libxcb,
  libxkbcommon,
  nspr,
  nss,
  pango,
  pipewire,
  systemdLibs,
  vulkan-loader,
  wayland,
  xdg-utils,
  nix-update-script,
}:

let
  # Libraries Chromium loads at runtime rather than recording in DT_NEEDED.
  runtimeLibPath = lib.makeLibraryPath [
    libGL
    libdrm
    libnotify
    libpulseaudio
    libsecret
    libva
    pipewire
    systemdLibs
    vulkan-loader
    wayland
  ];
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "yalqen";
  version = "0.5.30";
  __structuredAttrs = true;

  # Upstream ships Linux only as an AppImage, built with castLabs Electron
  # (wvcus); nixpkgs has no matching Electron fork to build it from source.
  src = fetchurl {
    url = "https://github.com/YSamed/yalqen/releases/download/v${finalAttrs.version}/Yalqen-${finalAttrs.version}-x64.AppImage";
    hash = "sha256-XHu+xtIrtltbW5tj2ZYxibwCHWRI6kBMVszROGiZd4U=";
  };

  appimageContents = appimageTools.extract {
    inherit (finalAttrs) pname version src;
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
    at-spi2-atk
    at-spi2-core
    cairo
    cups
    dbus
    expat
    glib
    gtk3
    libX11
    libXcomposite
    libXdamage
    libXext
    libXfixes
    libXrandr
    libgbm
    libxcb
    libxkbcommon
    nspr
    nss
    pango
    systemdLibs
  ];

  dontUnpack = true;
  dontBuild = true;
  dontWrapGApps = true;

  installPhase = ''
    runHook preInstall

    app=$out/libexec/yalqen
    mkdir -p $app
    cp -a ${finalAttrs.appimageContents}/. $app/
    chmod -R u+w $app

    # AppImage runtime files and the bundled GTK 2 tray shims: Electron on
    # NixOS uses the system libraries through the wrapper below.
    rm -rf $app/AppRun $app/.DirIcon $app/yalqen.png $app/usr

    # electron-updater cannot replace files in the read-only store; without
    # app-update.yml it reports updates as unsupported instead.
    rm -f $app/resources/app-update.yml

    install -Dm644 $app/yalqen.desktop $out/share/applications/yalqen.desktop
    substituteInPlace $out/share/applications/yalqen.desktop \
      --replace-fail 'Exec=AppRun %U' 'Exec=yalqen %U'
    install -Dm644 $app/resources/brand/icon-512.png \
      $out/share/icons/hicolor/512x512/apps/yalqen.png

    runHook postInstall
  '';

  preFixup = ''
    gappsWrapperArgs+=(
      --prefix LD_LIBRARY_PATH : ${runtimeLibPath}
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true}}"
      --suffix PATH : ${lib.makeBinPath [ xdg-utils ]}
    )

    makeShellWrapper $out/libexec/yalqen/yalqen $out/bin/yalqen "''${gappsWrapperArgs[@]}"
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Fast, privacy-minded Chromium-based web browser";
    homepage = "https://yalqen.com/";
    downloadPage = "https://github.com/YSamed/yalqen/releases";
    changelog = "https://github.com/YSamed/yalqen/blob/v${finalAttrs.version}/apps/browser/CHANGELOG.md";
    license = lib.licenses.mit;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "yalqen";
  };
})
