{
  lib,
  stdenvNoCC,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  nix-update-script,
  libgcc,
  dbus,
  ffmpeg-headless,
  libglvnd,
  libx11,
  libxcursor,
  libxi,
  libxkbcommon,
  qpdf,
  vulkan-loader,
  wayland,
}:

let
  guiLibraries = [
    dbus
    libglvnd
    libx11
    libxcursor
    libxi
    libxkbcommon
    vulkan-loader
    wayland
  ];
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lighter";
  version = "1.1.0";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchurl {
    url = "https://github.com/416rehman/Lighter/releases/download/v${finalAttrs.version}/lighter-app_${finalAttrs.version}-1_amd64.deb";
    hash = "sha256-D/D3uxMP+PBsCsIJ23uck1rfZDrpNR5/sXgPMnVztQw=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = [ libgcc ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib/lighter
    cp -a usr/lib/lighter/. $out/lib/lighter/
    cp -a usr/share $out/share

    tools=$out/libexec/lighter-tools
    mkdir -p $tools
    rm -rf $out/lib/lighter/tools
    ln -s ${lib.getExe' ffmpeg-headless "ffmpeg"} $tools/ffmpeg
    ln -s ${lib.getExe' ffmpeg-headless "ffprobe"} $tools/ffprobe
    ln -s ${lib.getExe' qpdf "qpdf"} $tools/qpdf

    # The CLI and its workers only need libgcc; the GUI needs the rest. The CLI
    # starts lighter-app from beside its own binary, so that path must be wrapped
    # too or the app launches without the library path.
    #
    # winit's Wayland backend has no drag-and-drop drops, so on a session with
    # XWayland use X11 where winit implements XDND; stay on Wayland without X11.
    mv $out/lib/lighter/lighter-app $out/lib/lighter/lighter-app-bin
    makeWrapper $out/lib/lighter/lighter $out/bin/lighter \
      --set-default LIGHTER_TOOLS_DIR $tools

    for app in $out/bin/lighter-app $out/lib/lighter/lighter-app; do
      makeWrapper $out/lib/lighter/lighter-app-bin $app \
        --set-default LIGHTER_TOOLS_DIR $tools \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath guiLibraries} \
        --run 'if [ -n "$DISPLAY" ]; then unset WAYLAND_DISPLAY WAYLAND_SOCKET; fi'
    done

    # Nautilus loads extensions-4 on GNOME 43 and later, extensions-3.0 before
    # that; both point at the one copy the .deb carries in lib/lighter.
    mkdir -p $out/lib/nautilus/extensions-4 $out/lib/nautilus/extensions-3.0
    ln -s $out/lib/lighter/libnautilus-lighter.so \
      $out/lib/nautilus/extensions-4/libnautilus-lighter.so
    ln -s $out/lib/lighter/libnautilus-lighter.so \
      $out/lib/nautilus/extensions-3.0/libnautilus-lighter.so

    # The `lighter serve` user unit, shipped disabled like upstream does. A
    # systemd.user.packages entry picks units up from lib/systemd/user.
    install -Dm644 usr/lib/systemd/user/lighter-serve.service \
      $out/lib/systemd/user/lighter-serve.service
    substituteInPlace $out/lib/systemd/user/lighter-serve.service \
      --replace-fail /usr/bin/lighter $out/bin/lighter

    # XFCE runs this at login so Thunar gets its custom actions; Thunar reads
    # them from the user's own uca.xml, which no package can write.
    install -Dm644 etc/xdg/autostart/io.github.lighter_app.lighter-shell.desktop \
      $out/etc/xdg/autostart/io.github.lighter_app.lighter-shell.desktop

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Compress, convert and resize 136 file formats offline (GUI, CLI and local web UI)";
    homepage = "https://github.com/416rehman/Lighter";
    downloadPage = "https://github.com/416rehman/Lighter/releases";
    changelog = "https://github.com/416rehman/Lighter/blob/main/CHANGELOG.md";
    license = with lib.licenses; [
      mit
      asl20
      gpl3Plus
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "lighter-app";
    platforms = [ "x86_64-linux" ];
  };
})
