{
  lib,
  rustPackages_1_100,
  fetchFromGitHub,
  fetchurl,
  concord,
  pkg-config,
  makeWrapper,
  copyDesktopItems,
  makeDesktopItem,
  wrapGAppsHook4,
  gtk4,
  pango,
  fontconfig,
  adwaita-icon-theme,
  gsettings-desktop-schemas,
  coreutils,
  curl,
  nix-update-script,
}:

let
  inherit (rustPackages_1_100) rustPlatform;
  version = "0.3.1";

  geosite = fetchurl {
    url = "https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/ad186cc553e5e0a9158cc2cb0174d50696516b9d/geosite.dat";
    hash = "sha256-OZOFk7bLx7FD2vSrBXo1dv4Bp38NexQN7z+fluGCsbI=";
  };

  country = fetchurl {
    url = "https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/ad186cc553e5e0a9158cc2cb0174d50696516b9d/country.mmdb";
    hash = "sha256-wD3OdwMbJK4/4aocIgbO34y7vQtWMAL26D9x1yqFhKo=";
  };
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "clash-lite";
  inherit version;
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "ClashLite";
    repo = "Clash-Lite";
    tag = "v${finalAttrs.version}";
    hash = "sha256-WX/r1itasEpz0Zr/31pYlPNg9xZk1tJ7CNrmMzba4+k=";
  };

  cargoDeps = rustPlatform.importCargoLock {
    lockFile = "${finalAttrs.src}/Cargo.lock";
    outputHashes = {
      "nsh-core-0.10.0" = "sha256-+UfSsuckUUjLmqFfdY0bxdp6kBeC3Z6EiHsRq3oJTis=";
    };
  };

  nativeBuildInputs = [
    pkg-config
    makeWrapper
    copyDesktopItems
    wrapGAppsHook4
  ];

  buildInputs = [
    gtk4
    pango
    fontconfig
    # GTK 4 reads its icon theme and GSettings schemas from XDG_DATA_DIRS.
    adwaita-icon-theme
    gsettings-desktop-schemas
  ];

  postPatch = ''
    # Upstream calls /usr/bin/curl directly on Unix; use the wrapped PATH instead.
    substituteInPlace src/subscriptions.rs \
      --replace-fail 'Command::new("/usr/bin/curl")' 'Command::new("curl")'
  '';

  preBuild = ''
    core_hash="$(${coreutils}/bin/sha256sum ${concord}/bin/concord | cut -d' ' -f1)"
    substituteInPlace scripts/concord.lock \
      --replace-fail "37e26a3c11c7ab8f7a0696561b5fca315f954bd4b8595209df9173caf75c740b" "$core_hash"
  '';

  doCheck = false;

  desktopItems = [
    (makeDesktopItem {
      name = "clashlite";
      desktopName = "Clash Lite";
      genericName = "Proxy Client";
      comment = "Lightweight desktop proxy client with bundled Concord";
      exec = "clashlite";
      icon = "clashlite";
      categories = [ "Network" ];
      startupWMClass = "clashlite";
      terminal = false;
    })
  ];

  postInstall = ''
    install -Dm644 ${geosite} $out/bin/GeoSite.dat
    install -Dm644 ${country} $out/bin/Country.mmdb

    install -Dm644 assets/icon.png $out/share/icons/hicolor/512x512/apps/clashlite.png
  '';

  preFixup = ''
    gappsWrapperArgs+=(
      --prefix PATH : "${lib.makeBinPath [ curl ]}"
    )
  '';

  postFixup = ''
    # Installed after fixup so neither stripping nor patchelf can change the
    # binary whose SHA-256 the host verified at compile time.
    install -Dm755 ${concord}/bin/concord $out/bin/concord
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Lightweight desktop proxy client with a tray-resident Concord core";
    homepage = "https://github.com/ClashLite/Clash-Lite";
    changelog = "https://github.com/ClashLite/Clash-Lite/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mkLicense {
      shortName = "polyFormNoncommercial100";
      fullName = "PolyForm Noncommercial License 1.0.0";
      url = "https://polyformproject.org/licenses/noncommercial/1.0.0/";
      free = false;
    };
    sourceProvenance = with lib.sourceTypes; [
      fromSource
      binaryNativeCode
    ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "clashlite";
  };
})
