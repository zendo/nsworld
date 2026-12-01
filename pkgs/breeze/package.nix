# Updating: bump `version` and the source `tag`, then refresh
#   src.hash          - nix hash path <extracted tarball of the tag>
#   pubspec.lock.json - yq -o=json pubspec.lock from the same tag
#   gitHashes         - nix-prefetch-git --url <url> --rev <rev>, for every
#                       `source: git` entry in the lock
#   cargoHash         - set to sha256-AAAA..., build, paste the reported `got:`
#   pluginBundles     - nix-prefetch-url <bundle-url>, when jsDelivr ships new ones

{
  lib,
  flutter350,
  fetchFromGitHub,
  fetchurl,
  rustPlatform,
  pkg-config,
  webkitgtk_4_1,
  libayatana-appindicator,
  gtk3,
  curl,
  libx11,
  libxi,
}:

let
  src = fetchFromGitHub {
    owner = "breeze-project-org";
    repo = "Breeze";
    tag = "v3.1.1";
    hash = "sha256-0+3uWcfcTvAeT5niz0hF5k69zMB9zX9xldHlfz7IHEw=";
  };

  # build.rs downloads these bundles from jsDelivr while compiling the crate and
  # falls back to the files already in assets/ when it cannot reach the network.
  pluginBundles = {
    jm-comic = fetchurl {
      name = "jm-comic.bundle.cjs";
      url = "https://cdn.jsdelivr.net/npm/breeze-plugin-jm-comic@latest/dist/breeze-plugin-jm-comic.bundle.cjs";
      hash = "sha256-KF1qV0uUYpRB5X3u8dvjgme0cu336SN2HvApRb7b0IM=";
    };
    bika-comic = fetchurl {
      name = "bika-comic.bundle.cjs";
      url = "https://cdn.jsdelivr.net/npm/breeze-plugin-bika-comic@latest/dist/breeze-plugin-bika-comic.bundle.cjs";
      hash = "sha256-3o1za/sm7sYFzcMY82qorwFXHxsW/KJ5Ved4UYnAf8M=";
    };
  };

  # `hook/build.dart` shells out to cargo, which the sandbox cannot do, so the
  # crate is built here and the hook is dropped again below.
  windcore = rustPlatform.buildRustPackage {
    pname = "breeze-windcore";
    version = "0.1.0";

    inherit src;
    sourceRoot = "${src.name}/rust";

    cargoHash = "sha256-oMT3CPRsv2xkNXD+zqgJaVlScUWu70oR25+omkEKtgE=";
    # Same feature set as hook/build.dart.
    cargoBuildFlags = [
      "--features"
      "host-fronting"
    ];

    nativeBuildInputs = [
      pkg-config
      rustPlatform.bindgenHook
    ];

    # The crate's unit tests cover its own db/qjs/decode code and would
    # recompile the whole dependency tree in the test profile, so skip them.
    doCheck = false;

    # nixpkgs' cargo hook points zstd-sys and libsqlite3-sys at the system
    # libraries; build the vendored sources instead so libwindcore.so needs no
    # rpath of its own.
    preBuild = ''
      unset ZSTD_SYS_USE_PKG_CONFIG LIBSQLITE3_SYS_USE_PKG_CONFIG
    '';

    postPatch = ''
      mkdir -p assets
      cp ${pluginBundles.jm-comic} assets/jm-comic.bundle.cjs
      cp ${pluginBundles.bika-comic} assets/bika-comic.bundle.cjs
    '';
  };
in
flutter350.buildFlutterApplication (finalAttrs: {
  pname = "breeze";
  version = "3.1.1";

  inherit src;

  pubspecLock = lib.importJSON ./pubspec.lock.json;

  gitHashes = {
    permission_handler_windows = "sha256-XV+botjnM2GSOmWzHmOK8pHG/jZ0rqQQ64tLUjW4msI=";
    tray_manager = "sha256-jxMgVOarzMDg4yuluD2utZ9u659KJr1bY5vuW3VivT4=";
  };

  # The hook only compiles libwindcore.so, replace built by `windcore`.
  postPatch = ''
    rm -rf hook
  '';

  # Native asset hooks run with a sanitized environment: PATH survives but
  # PKG_CONFIG_PATH does not, so plugins probing gtk/x11 through pkg-config
  # would fail. Restore the search path in a wrapper they pick up from PATH.
  preBuild = ''
    mkdir -p pkgconfig-shim
    cat > pkgconfig-shim/pkg-config <<EOF
    #!/bin/sh
    export PKG_CONFIG_PATH=$PKG_CONFIG_PATH
    exec ${pkg-config}/bin/pkg-config "\$@"
    EOF
    chmod +x pkgconfig-shim/pkg-config
    export PATH=$PWD/pkgconfig-shim:$PATH
  '';

  buildInputs = [
    webkitgtk_4_1
    libayatana-appindicator
    gtk3
    curl
    libx11
    libxi
  ];

  # Found at runtime through the app's `$ORIGIN/lib` rpath.
  postInstall = ''
    install -Dm755 ${windcore}/lib/libwindcore.so $out/app/breeze/lib/libwindcore.so

    install -Dm644 asset/image/app-icon.png \
      $out/share/icons/hicolor/512x512/apps/io.github.windy.breeze.png
    install -Dm644 flatpak/io.github.windy.breeze.desktop \
      $out/share/applications/io.github.windy.breeze.desktop
  '';

  meta = {
    description = "使用 Flutter 构建的漫画阅读器，通过插件提供漫画源支持";
    homepage = "https://github.com/breeze-project-org/Breeze";
    changelog = "https://github.com/breeze-project-org/Breeze/blob/${finalAttrs.src.rev}/CHANGELOG.md";
    license = lib.licenses.mpl20;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "breeze";
  };
})
