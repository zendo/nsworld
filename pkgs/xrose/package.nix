{
  lib,
  stdenvNoCC,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  nix-update-script,
  libgcc,
  libgbm,
  mesa,
  libxcb,
  libxkbcommon,
  libglvnd,
  wayland,
  pipewire,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "xrose";
  version = "0.6.1";
  __structuredAttrs = true;

  src = fetchurl {
    url = "https://github.com/zuoxinyu/xrose/releases/download/v${finalAttrs.version}/Xrose-${finalAttrs.version}-linux-amd64-lite.deb";
    hash = "sha256-WI6JAS77Wz5W2/F/U4G2nmnm6Vp+6FgK5TYU91kBHow=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
  ];

  buildInputs = [
    libgcc.lib
    libgbm
    libxcb
    libxkbcommon # including libxkbcommon-x11
  ];

  # EGL, Wayland and PipeWire are loaded at run time, not through RPATH.
  runtimeDependencies = [
    mesa
    libglvnd
    wayland
    pipewire
  ];

  # The binary is already stripped upstream.
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out
    cp -a usr/. $out/

    runHook postInstall
  '';

  # The app resolves share/xrose relative to bin/, so the binary must stay in
  # $out/bin with share/ next to it.
  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Xray and sing-box desktop client built with GPUI";
    homepage = "https://github.com/zuoxinyu/xrose";
    downloadPage = "https://github.com/zuoxinyu/xrose/releases";
    changelog = "https://github.com/zuoxinyu/xrose/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Plus;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "xrose-app";
  };
})
