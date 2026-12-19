{
  lib,
  rustPlatform,
  fetchFromGitHub,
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
  version = "1.1.0";
  __structuredAttrs = true;
  strictDeps = true;

  # Cargo.toml is already 1.1.0, but the latest tag is v1.0.1.
  src = fetchFromGitHub {
    owner = "kem-a";
    repo = "kiwi-weather";
    rev = "f0682654e077e2d523158ee4bf3f6223ffadbeb8";
    hash = "sha256-iduTjpNSuF1wwxYWsTnF0qLwftQAuX0HL9P7I4Wen9w=";
  };

  cargoHash = "sha256-Ltx67QQ945mqCYXgKiS8WRepEIjcCvvs4zVZot7GGR4=";

  nativeBuildInputs = [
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
