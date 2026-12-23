{
  lib,
  rustPlatform,
  fetchFromGitHub,
  gettext,
  pkg-config,
  wayland-scanner,
  wrapGAppsHook4,
  adwaita-icon-theme,
  aws-lc,
  gsettings-desktop-schemas,
  gtk4,
  libadwaita,
  pango,
  wayland,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "kiwi-weather";
  version = "1.1.1";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "kem-a";
    repo = "kiwi-weather";
    tag = "v${finalAttrs.version}";
    hash = "sha256-7ycAe1M27oZR+IndADBi+W3VfU4vRtsJumA2YiAm+vw=";
  };

  cargoHash = "sha256-Ih2mjMDr4hykhVcXAnMcJA0dNWllSbguBcUlVkhZ3Gk=";

  nativeBuildInputs = [
    gettext # build.rs and postInstall run msgfmt on po/*.po
    pkg-config
    # build.rs runs wayland-scanner to generate the KWin decoration protocol.
    wayland-scanner
    wrapGAppsHook4
  ];

  buildInputs = [
    aws-lc # rustls' aws-lc-rs provider, which the cargo hook expects from the system
    gtk4
    libadwaita
    pango
    wayland
    # The GTK 4 shell picks up its icon theme and GSettings schemas from the
    # wrapper's XDG_DATA_DIRS, not from the binary's RPATH.
    adwaita-icon-theme
    gsettings-desktop-schemas
  ];

  postInstall = ''
    install -Dm644 data/com.github.KiwiWeather.desktop \
      $out/share/applications/com.github.KiwiWeather.desktop
    install -Dm644 data/com.github.KiwiWeather.metainfo.xml \
      $out/share/metainfo/com.github.KiwiWeather.metainfo.xml
    install -d $out/share/icons
    cp -r data/icons/hicolor $out/share/icons/

    for lang in $(grep -v '^#' po/LINGUAS); do
      install -d $out/share/locale/$lang/LC_MESSAGES
      msgfmt -o $out/share/locale/$lang/LC_MESSAGES/kiwi-weather.mo po/$lang.po
    done

    install -Dm644 LICENSE assets/icons/LICENSE-meteocons \
      -t $out/share/licenses/kiwi-weather
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Weather for the GNOME and KDE desktops, in the style of macOS Weather";
    homepage = "https://github.com/kem-a/kiwi-weather";
    license = with lib.licenses; [
      gpl3Plus
      mit # weather icons from Meteocons
    ];
    platforms = lib.platforms.linux;
    mainProgram = "kiwi-weather";
  };
})
