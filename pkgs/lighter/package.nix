{
  lib,
  stdenvNoCC,
  fetchurl,
  dpkg,
  libgcc,
  ffmpeg-headless,
  qpdf,
  autoPatchelfHook,
  makeWrapper,
  vulkan-loader,
  libglvnd,
  wayland,
  libxkbcommon,
  libx11,
  libxcursor,
  libxi,
  dbus,
}:

let
  appLibraries = lib.makeLibraryPath [
    vulkan-loader
    libglvnd
    wayland
    libxkbcommon
    libx11
    libxcursor
    libxi
    dbus
  ];
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lighter";
  version = "1.0.2";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchurl {
    url = "https://github.com/416rehman/Lighter/releases/download/v${finalAttrs.version}/lighter-app_${finalAttrs.version}-1_amd64.deb";
    hash = "sha256-M7+loXYJ9addNJRgO8tTFBUs6xmqJbWMyGM5jmCNURc=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = [ libgcc ];

  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib/lighter $out/bin
    cp -a usr/lib/lighter/. $out/lib/lighter/
    cp -a usr/share $out/share

    tools=$out/libexec/lighter-tools
    mkdir -p $tools
    rm -rf $out/lib/lighter/tools
    ln -s ${lib.getExe' (lib.getBin ffmpeg-headless) "ffmpeg"} $tools/ffmpeg
    ln -s ${lib.getExe' (lib.getBin ffmpeg-headless) "ffprobe"} $tools/ffprobe
    ln -s ${lib.getExe' (lib.getBin qpdf) "qpdf"} $tools/qpdf

    makeWrapper $out/lib/lighter/lighter $out/bin/lighter \
      --set-default LIGHTER_TOOLS_DIR $tools

    makeWrapper $out/lib/lighter/lighter-app $out/bin/lighter-app \
      --set-default LIGHTER_TOOLS_DIR $tools \
      --prefix LD_LIBRARY_PATH : ${appLibraries}

    # Nautilus extension, plus the copy Files 3.x looks for in its older
    # directory.
    install -Dm755 usr/lib/lighter/libnautilus-lighter.so \
      $out/lib/nautilus/extensions-4/libnautilus-lighter.so
    mkdir -p $out/lib/nautilus/extensions-3.0
    ln -s $out/lib/nautilus/extensions-4/libnautilus-lighter.so \
      $out/lib/nautilus/extensions-3.0/libnautilus-lighter.so

    # `lighter serve` user unit, shipped disabled like upstream does.
    install -Dm644 usr/lib/systemd/user/lighter-serve.service \
      $out/lib/systemd/user/lighter-serve.service
    substituteInPlace $out/lib/systemd/user/lighter-serve.service \
      --replace-fail "/usr/bin/lighter" "$out/bin/lighter"

    # XFCE sessions run this at login so Thunar gets its custom actions.
    install -Dm644 etc/xdg/autostart/io.github.lighter_app.lighter-shell.desktop \
      $out/etc/xdg/autostart/io.github.lighter_app.lighter-shell.desktop

    runHook postInstall
  '';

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
