{
  lib,
  stdenv,
  fetchFromGitHub,
  pkg-config,
  glib,
  wrapGAppsHook4,
  ladspa-header,
  pipewire,
  libsndfile,
  gtk4,
  libadwaita,
  cairo,
  pango,
  gsettings-desktop-schemas,
  hicolor-icon-theme,
  nix-update-script,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "tonewood";
  version = "0.1.0";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "coxackie";
    repo = "tonewood";
    tag = finalAttrs.version;
    hash = "sha256-eAfWc+ZYO2qycf60Y2+49dYXhbetAWFl54VIqnAJrNY=";
  };

  nativeBuildInputs = [
    pkg-config
    glib # glib-compile-resources
    wrapGAppsHook4
    ladspa-header
  ];

  buildInputs = [
    pipewire
    libsndfile
    gtk4
    libadwaita
    glib
    cairo
    pango
    gsettings-desktop-schemas
    hicolor-icon-theme
  ];

  buildPhase = ''
    runHook preBuild
    make -j$NIX_BUILD_CORES gui
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    make install install-gui install-gnome PREFIX="$out"
    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Lightweight PipeWire audio effects engine and controller";
    longDescription = ''
      Tonewood applies stereo effects across music players, browsers and
      other apps, with or without a graphical interface. It remembers settings
      per output device and includes a GTK4/libadwaita client plus an optional
      GNOME Shell 51 top-bar extension.
    '';
    homepage = "https://github.com/coxackie/tonewood";
    changelog = "https://github.com/coxackie/tonewood/releases/tag/${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
    mainProgram = "tonewood-gtk";
  };
})
