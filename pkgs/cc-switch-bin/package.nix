{
  lib,
  stdenvNoCC,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  wrapGAppsHook3,
  glib-networking,
  libayatana-appindicator,
  libsoup_3,
  openssl,
  webkitgtk_4_1,
  nix-update-script,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "cc-switch";
  version = "4.0.60";
  __structuredAttrs = true;

  src = fetchurl {
    url = "https://github.com/farion1231/cc-switch/releases/download/v${finalAttrs.version}/CC-Switch-v${finalAttrs.version}-Linux-x86_64.deb";
    hash = "sha256-0/79argH5VuhvhE209nTVjCfKMobZTtGAEbiOsDRnwI=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    wrapGAppsHook3
  ];

  buildInputs = [
    glib-networking
    libayatana-appindicator
    libsoup_3
    openssl
    webkitgtk_4_1
  ];

  # libappindicator-sys dlopens the tray implementation at runtime.
  runtimeDependencies = [
    glib-networking
    libayatana-appindicator
  ];

  installPhase = ''
    runHook preInstall
    cp -a usr/. $out/
    runHook postInstall
  '';

  # The upstream binary is already stripped, and its DWARF would not survive
  # the RPATH rewriting done by autoPatchelfHook.
  dontStrip = true;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "All-in-one assistant for Claude Code, Codex, OpenCode and Gemini CLI";
    homepage = "https://ccswitch.io";
    downloadPage = "https://github.com/farion1231/cc-switch/releases";
    changelog = "https://github.com/farion1231/cc-switch/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "cc-switch";
  };
})
