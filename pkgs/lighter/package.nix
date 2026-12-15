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
  # dlopen'd by the desktop app at runtime (winit/wgpu/zbus), so they never show
  # up as DT_NEEDED and autoPatchelf cannot see them.
  vulkan-loader,
  libglvnd,
  wayland,
  libxkbcommon,
  libx11,
  libxcursor,
  libxi,
  dbus,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lighter";
  version = "1.0.1";
  __structuredAttrs = true;
  strictDeps = true;

  # The .deb is used as-is, minus the FFmpeg and qpdf copies it bundles: those
  # take 345 MB and only matter as external processes (see LIGHTER_TOOLS_DIR).
  src = fetchurl {
    url = "https://github.com/416rehman/Lighter/releases/download/v${finalAttrs.version}/lighter-app_${finalAttrs.version}-1_amd64.deb";
    hash = "sha256-9LgIOrTnKj5KNBl+XNhagzuI9Np4865pEWoCPeq0DjM=";
  };

  # dpkg's setup hook teaches unpackPhase to extract .deb payloads (into `root`).
  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
  ];

  # Only glibc and libgcc_s are linked; everything else is dlopen'd.
  buildInputs = [
    libgcc
    ffmpeg-headless
    qpdf
  ];

  # Upstream ships these binaries prebuilt; rewriting them gains little and the
  # .deb payload is not ours to trim.
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib/lighter $out/bin
    cp -a usr/lib/lighter/. $out/lib/lighter/
    rm -rf $out/lib/lighter/tools

    # `lighter` runs ffmpeg, ffprobe and qpdf out of process; it looks for them
    # under LIGHTER_TOOLS_DIR (the bundled tools/ directory next to the
    # executables is only its default, and it never searches PATH).
    install -d $out/libexec/lighter-tools
    ln -s ${lib.getExe' (lib.getBin ffmpeg-headless) "ffmpeg"} $out/libexec/lighter-tools/ffmpeg
    ln -s ${lib.getExe' (lib.getBin ffmpeg-headless) "ffprobe"} $out/libexec/lighter-tools/ffprobe
    ln -s ${lib.getExe' (lib.getBin qpdf) "qpdf"} $out/libexec/lighter-tools/qpdf

    # Desktop app: needs the dlopen'd windowing/render libraries on its library path.
    # 1.0.1 requests a wl_surface frame callback before its first buffer, which
    # KWin never answers, so the window stays invisible on Plasma's Wayland
    # session; LIGHTER_FORCE_X11=1 runs it through XWayland instead.
    makeWrapper $out/lib/lighter/lighter-app $out/bin/lighter-app \
      --set-default LIGHTER_TOOLS_DIR $out/libexec/lighter-tools \
      --run 'if [ -n "$LIGHTER_FORCE_X11" ] && [ -n "$DISPLAY" ]; then unset WAYLAND_DISPLAY; fi' \
      --prefix LD_LIBRARY_PATH : ${
        lib.makeLibraryPath [
          vulkan-loader
          libglvnd
          wayland
          libxkbcommon
          libx11
          libxcursor
          libxi
          dbus
        ]
      }

    # The CLI needs no libraries of its own, only the tool directory above.
    makeWrapper $out/lib/lighter/lighter $out/bin/lighter \
      --set-default LIGHTER_TOOLS_DIR $out/libexec/lighter-tools

    cp -a usr/share $out/share

    # Nautilus extension; its own copy lives next to the other libraries too
    # because the app loads it from there.
    install -Dm755 usr/lib/lighter/libnautilus-lighter.so \
      $out/lib/nautilus/extensions-4/libnautilus-lighter.so
    # Files 3.x reads the same extension from the older directory.
    install -d $out/lib/nautilus/extensions-3.0
    ln -s $out/lib/nautilus/extensions-4/libnautilus-lighter.so \
      $out/lib/nautilus/extensions-3.0/libnautilus-lighter.so

    # User unit for `lighter serve`, disabled by default like upstream does.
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
