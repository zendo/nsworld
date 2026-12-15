# https://github.com/HuaDeity/flclash-nix
{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  fetchurl,
  fetchzip,
  flutter350,
  rustPackages_1_100,
  concord,
  coreutils,
  pkg-config,
  gtk3,
  libx11,
  copyDesktopItems,
  makeDesktopItem,
  nix-update-script,
}:

let
  flutter = flutter350;
  inherit (rustPackages_1_100) rustPlatform;
  version = "0.9.6";

  flclashRaw = fetchFromGitHub {
    owner = "concord-net";
    repo = "FlClash";
    rev = "dc3f620159197a3bfeb99f6d70185266d314de42";
    hash = "sha256-epVRd1YugQ/7dpt5fQ6Q37rmNi7nTBHEyNDZNePfnAk=";
  };

  prismUi = fetchFromGitHub {
    owner = "chen08209";
    repo = "prism_ui";
    rev = "be311026e8951345a39a9152559aa924fd9dc021";
    hash = "sha256-rRyH2Gx4RCIDru6S/1x+OCx9RjuqCTZ5M2LY4gt8LcQ=";
  };

  # The release build overwrites this tracked empty file with the CA bundle
  # pinned in the release workflow.
  caBundle = fetchurl {
    url = "https://curl.se/ca/cacert-2026-09-25.pem";
    hash = "sha256-pBtdNWrql6Up/ifg9zFtL52UbXWSdHbPnPG5BjfQBQU=";
  };

  # Upstream's default sqlite3 hook downloads a prebuilt library; compile the
  # bundled amalgamation instead so the build stays offline.
  sqliteAmalgamation = fetchzip {
    url = "https://sqlite.org/2025/sqlite-amalgamation-3500200.zip";
    hash = "sha256-bRqksNHv9HVUFR85g6hdzVRcl/L0GnciPOltBOh6J14=";
  };

  # Submodule content plus the fetched CA bundle that the Flutter build and
  # pub2nix's path-dependency copies both read.
  src = stdenvNoCC.mkDerivation {
    name = "source";
    dontUnpack = true;
    buildPhase = ''
      runHook preBuild
      cp -a ${flclashRaw} $out
      chmod -R u+w $out
      mkdir -p $out/plugins/prism_ui
      cp -a ${prismUi}/. $out/plugins/prism_ui/
      mkdir -p $out/concord/assets
      cp ${caBundle} $out/concord/assets/ca-certificates.crt
      runHook postBuild
    '';
    dontInstall = true;
    dontFixup = true;
  };

  helper = rustPlatform.buildRustPackage {
    pname = "flclash-helper";
    version = version;
    __structuredAttrs = true;
    strictDeps = true;

    src = flclashRaw;
    sourceRoot = "${flclashRaw.name}/services/helper";
    cargoHash = "sha256-UVSdSOK8+Yfttp7OK1IXB8XuMyx3+HdhOXBdlz6nffs=";

    env = {
      CORE_NAME = "FlClashCore";
    };

    doCheck = false;

    preBuild = ''
      export CORE_SHA256="$(${coreutils}/bin/sha256sum ${concord}/bin/concord | cut -d' ' -f1)"
    '';
  };

  rustApi = rustPlatform.buildRustPackage {
    pname = "flclash-rust-api";
    version = version;
    __structuredAttrs = true;
    strictDeps = true;

    src = flclashRaw;
    sourceRoot = "${flclashRaw.name}/plugins/rust_api/rust";
    cargoHash = "sha256-iF5+azB7pNnuaK3ZvollWsU6PEfkEo0RUTn+eq1gH6c=";

    nativeBuildInputs = [ pkg-config ];
    buildInputs = [
      gtk3
      libx11
    ];

    doCheck = false;

    installPhase = ''
      runHook preInstall
      install -Dm755 \
        "$(find -L target -type f -name librust_api.so -print -quit)" \
        $out/lib/librust_api.so
      runHook postInstall
    '';
  };
in
flutter.buildFlutterApplication (finalAttrs: {
  pname = "flclash";
  inherit version src;

  pubspecLock = lib.importJSON ./pubspec.lock.json;

  customSourceBuilders.sqlite3 =
    { version, src, ... }:
    stdenvNoCC.mkDerivation {
      pname = "sqlite3";
      inherit version src;
      inherit (src) passthru;
      installPhase = ''
        runHook preInstall
        cp -r . $out
        runHook postInstall
      '';
    };

  nativeBuildInputs = [ copyDesktopItems ];

  buildInputs = [
    gtk3
    libx11
  ];

  postPatch = ''
    cp ${sqliteAmalgamation}/sqlite3.c sqlite3.c
    cp ${sqliteAmalgamation}/sqlite3.h sqlite3.h
    substituteInPlace pubspec.yaml \
      --replace-fail '    setup:
      build_assets: true
    rust_api:
      build_assets: true' '    setup:
      build_assets: false
    rust_api:
      build_assets: false
    sqlite3:
      source: source
      path: sqlite3.c'
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "FlClash";
      desktopName = "FlClash";
      genericName = "FlClash";
      exec = "FlClash %U";
      icon = "FlClash";
      categories = [ "Network" ];
      keywords = [
        "FlClash"
        "Clash"
        "Concord"
        "Proxy"
      ];
      mimeTypes = [
        "x-scheme-handler/clash"
        "x-scheme-handler/clashmeta"
        "x-scheme-handler/flclash"
      ];
      startupNotify = true;
      startupWMClass = "com.follow.clash";
    })
  ];

  extraWrapProgramArgs = [
    "--prefix"
    "LD_LIBRARY_PATH"
    ":"
    "${placeholder "out"}/app/flclash/lib"
  ];

  postInstall = ''
    install -Dm755 ${concord}/bin/concord $out/app/flclash/FlClashCore
    install -Dm755 ${helper}/bin/helper $out/app/flclash/FlClashHelperService
    install -Dm755 ${rustApi}/lib/librust_api.so $out/app/flclash/lib/librust_api.so

    core_hash="$(${coreutils}/bin/sha256sum $out/app/flclash/FlClashCore | cut -d' ' -f1)"
    printf '{"coreSha256":"%s","files":["FlClashCore","FlClashHelperService","manifest.json"]}\n' \
      "$core_hash" > $out/app/flclash/manifest.json

    for size in 128x128 256x256; do
      install -Dm644 assets/images/icon.png \
        $out/share/icons/hicolor/$size/apps/FlClash.png
    done
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Multi-platform proxy client based on the Concord core";
    homepage = "https://github.com/concord-net/FlClash";
    downloadPage = "https://github.com/concord-net/FlClash/releases";
    changelog = "https://github.com/concord-net/FlClash/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    platforms = [ "x86_64-linux" ];
    mainProgram = "FlClash";
  };
})
