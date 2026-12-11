{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  dpkg,
  makeWrapper,
  wrapGAppsHook3,
  nix-update-script,
  coreutils,
  util-linux,
  xdg-utils,
  gnugrep,
  alsa-lib,
  cups,
  glib-networking,
  gtk3,
  libxshmfence,
  libayatana-appindicator,
  libdrm,
  libgbm,
  libGL,
  libnotify,
  libpulseaudio,
  libsecret,
  nss,
  pciutils,
  pipewire,
  speechd-minimal,
  systemdLibs,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "paseo";
  version = "0.21.1";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchurl {
    url = "https://github.com/getpaseo/paseo/releases/download/v${finalAttrs.version}/Paseo-${finalAttrs.version}-amd64.deb";
    hash = "sha256-XyG+CsBo/ZlDOEnZxfP7kGqc13Uq9RFjw/NYXqjdWXY=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
  ];

  # GTK propagates most of the X11/atk/cairo/pango stack needed by DT_NEEDED.
  # The rest below are loaded by Chromium on demand.
  buildInputs = [
    stdenv.cc.cc.lib
    alsa-lib
    cups
    glib-networking
    gtk3
    libgbm
    systemdLibs
    libGL
    libayatana-appindicator
    libdrm
    libnotify
    libpulseaudio
    libsecret
    libxshmfence
    nss
    pciutils
    pipewire
    speechd-minimal
  ];

  # Electron and its native addons load some libraries by name at runtime.
  runtimeDependencies = [
    glib-networking
    libayatana-appindicator
    libnotify
    libsecret
    nss
  ];

  # Only the musl-flavoured msgpackr addons need musl's libc.so; the glibc
  # variants are the ones loaded on this host.
  autoPatchelfIgnoreMissingDeps = [ "libc.so" ];
  appendRunpaths = [ "$ORIGIN" ];

  dontConfigure = true;
  dontBuild = true;

  # The shipped launcher is a shell script that probes user namespaces; keep it
  # intact rather than wrapping Paseo.bin directly.
  dontWrapGApps = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/libexec $out/share/applications
    cp -a opt/Paseo $out/libexec/paseo
    chmod -R u+w $out/libexec/paseo

    cp -a usr/share/icons $out/share/
    install -Dm644 usr/share/applications/Paseo.desktop \
      $out/share/applications/paseo.desktop
    substituteInPlace $out/share/applications/paseo.desktop \
      --replace-fail 'Exec=/opt/Paseo/Paseo %U' 'Exec=paseo %U'

    runHook postInstall
  '';

  preFixup = ''
    makeShellWrapper $out/libexec/paseo/Paseo $out/bin/paseo \
      "''${gappsWrapperArgs[@]}" \
      --prefix PATH : ${
        lib.makeBinPath [
          coreutils
          gnugrep
          util-linux
          xdg-utils
        ]
      } \
      --set CHROME_DESKTOP paseo.desktop
  '';

  # The app has no --version mode: a normal launch starts the whole Electron
  # UI. Running its binary as Node only checks that the patched executable and
  # its bundled runtime are usable.
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    ELECTRON_RUN_AS_NODE=1 $out/bin/paseo -e '
      if (!process.versions.electron) process.exit(1);
      console.log(process.versions.electron);
    '
    runHook postInstallCheck
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Desktop app for orchestrating multiple coding agents";
    homepage = "https://paseo.sh";
    downloadPage = "https://github.com/getpaseo/paseo/releases";
    changelog = "https://github.com/getpaseo/paseo/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.asl20;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "paseo";
  };
})
