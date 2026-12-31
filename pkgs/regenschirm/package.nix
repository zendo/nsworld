{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  wrapGAppsHook4,
  dbus,
  glib,
  gtk4,
  libadwaita,
  libshumate,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "regenschirm";
  version = "1.11.2";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "bartkrauler";
    repo = "Regenschirm";
    tag = "v${finalAttrs.version}";
    hash = "sha256-EGwfjoUDOFZlWXtPdJ/yEqv/om84IEHZk18ZrIoIMeE=";
  };

  cargoHash = "sha256-Gcd+yZLjaYrzX2ku74IjmHwHT9pMScuzQNKfeL3Y6Cw=";

  nativeBuildInputs = [
    # build.rs calls glib-compile-schemas for the development schema dir.
    glib
    pkg-config
    wrapGAppsHook4
  ];

  nativeCheckInputs = [
    # GTestDBus launches a private bus for the unit tests.
    dbus
  ];

  buildInputs = [
    glib
    gtk4
    libadwaita
    libshumate
  ];

  postInstall = ''
    app_id=io.github.bartkrauler.Regenschirm

    install -Dm644 data/$app_id.gschema.xml \
      $out/share/glib-2.0/schemas/$app_id.gschema.xml
    glib-compile-schemas --strict $out/share/glib-2.0/schemas
    install -Dm644 data/$app_id.desktop \
      $out/share/applications/$app_id.desktop
    install -Dm644 data/$app_id.metainfo.xml \
      $out/share/metainfo/$app_id.metainfo.xml
    install -Dm644 data/$app_id.search-provider.ini \
      $out/share/gnome-shell/search-providers/$app_id.search-provider.ini

    # The upstream D-Bus services hardcode the Flatpak prefix.
    install -dm755 $out/share/dbus-1/services
    substitute data/$app_id.service $out/share/dbus-1/services/$app_id.service \
      --replace-fail /app/bin/regenschirm $out/bin/regenschirm
    substitute data/$app_id.SearchProvider.service \
      $out/share/dbus-1/services/$app_id.SearchProvider.service \
      --replace-fail /app/bin/regenschirm $out/bin/regenschirm

    install -d $out/share/icons
    cp -r data/icons/hicolor $out/share/icons/

    install -Dm644 LICENSE -t $out/share/licenses/regenschirm
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "GTK4/libadwaita weather app with DWD forecasts, warnings and rain radar";
    homepage = "https://github.com/bartkrauler/Regenschirm";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
    mainProgram = "regenschirm";
  };
})
