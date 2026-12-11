{
  lib,
  stdenvNoCC,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  gcc-unwrapped,
  libdrm,
  libglvnd,
  libpulseaudio,
  pipewire,
  libxcb,
  libxcb-wm,
  glib,
  qt6,
  vulkan-loader,
  wayland,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "ladybird";
  version = "2026.50.1";
  __structuredAttrs = true;

  src = fetchurl {
    url = "https://apt.ladybird.org/pool/main/l/ladybird/ladybird_${finalAttrs.version}-1~ubuntu26.04_amd64.deb";
    hash = "sha256-6WaaSMEy7lN4ezB1Vn1TaMqqUT98NOO2VeFs+lwyyRY=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = [
    # C++ runtime plus libatomic/libgcc_s, needed by the binary and every helper.
    gcc-unwrapped.lib
    libdrm
    libglvnd
    libpulseaudio
    pipewire
    libxcb
    libxcb-wm
    glib
    qt6.qtbase
    qt6.qtpositioning
  ];

  runtimeDependencies = [
    libglvnd
    vulkan-loader
    wayland
  ];

  # Referenced by name in the binary but only ever loaded when present
  # (GLESv1 for compositors that ask for it, Steam API for game overlays).
  autoPatchelfIgnoreMissingDeps = [
    "libGLES_CM.so.1"
    "libsteam_api.so"
  ];

  # The bundle resolves `libexec/`, `lib/` and `share/Lagom` relative to the
  # executable, so keep the same layout the .deb installs into /opt/ladybird.
  installPhase = ''
    runHook preInstall

    mkdir -p $out/opt
    cp -a opt/ladybird $out/opt/
    chmod -R u+w $out/opt/ladybird

    mkdir -p $out/share
    cp -a usr/share/. $out/share/

    for prog in ladybird ladybird-driver; do
      makeWrapper $out/opt/ladybird/bin/$prog $out/bin/$prog \
        --prefix QT_PLUGIN_PATH : ${qt6.qtbase}/lib/qt-6/plugins
    done

    substituteInPlace \
      $out/share/applications/org.ladybird.Ladybird.desktop \
      $out/share/dbus-1/services/org.ladybird.Ladybird.service \
      --replace-fail /opt/ladybird/bin/ladybird $out/bin/ladybird

    runHook postInstall
  '';

  installCheckPhase = ''
    runHook preInstallCheck
    QT_QPA_PLATFORM=offscreen $out/bin/ladybird --version
    runHook postInstallCheck
  '';

  doInstallCheck = true;

  passthru.updateScript = ./update.sh;

  # qtbase's setup hook cannot wrap our scripts, the wrappers are made by hand.
  dontWrapQtApps = true;

  meta = {
    description = "Truly independent web browser, using a novel engine based on web standards";
    homepage = "https://ladybird.org";
    downloadPage = "https://apt.ladybird.org/pool/main/l/ladybird/";
    license = lib.licenses.bsd2;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    maintainers = with lib.maintainers; [ ];
    mainProgram = "ladybird";
  };
})
