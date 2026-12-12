{
  lib,
  stdenv,
  fetchurl,
  unzip,
  nodejs,
  node-gyp,
  python3,
  makeWrapper,
  makeDesktopItem,
  copyDesktopItems,
  electron_43,
  nix-update-script,
}:

let
  version = "3.4.14";
  electron = electron_43;

  # Like the Flathub manifest, this uses the compiled main/preload/renderer
  # bundle upstream publishes for the release: it is the output of the nx +
  # esbuild pipeline over apps/desktop, which is the only part of the monorepo
  # that is not a plain library build.
  bundle = fetchurl {
    url = "https://github.com/streetwriters/notesnook/releases/download/v${version}/notesnook_build_v${version}.zip";
    hash = "sha256-RqFla4KSGIOQV6fl/+KRUOvo+EOGRiTpJ0gLGOl+4Z0=";
  };

  # apps/desktop/electron-builder.config.js keeps exactly these packages
  # unpacked next to the bundle; everything else the main process needs is
  # already compiled into electron.js. Versions follow
  # apps/desktop/package-lock.json, not the app version.
  npmPackage =
    name: pkgVersion: hash:
    fetchurl {
      url = "https://registry.npmjs.org/${name}/-/${lib.last (lib.splitString "/" name)}-${pkgVersion}.tgz";
      inherit hash;
    };

  nodeModules = {
    better-sqlite3-multiple-ciphers =
      npmPackage "better-sqlite3-multiple-ciphers" "12.11.1"
        "sha256-ATiMePRs5jxq7AIfZ7NkzGe9Y37bpk963QwCMM5fd3o=";
    bindings = npmPackage "bindings" "1.5.0" "sha256-13eBF4xb2JqRsfbFVWrNURsbWSfrE+KtgYnKwp7rCQc=";
    file-uri-to-path =
      npmPackage "file-uri-to-path" "1.0.0"
        "sha256-VEDN9n51q5bzamvmPB1MPVQlWx0JcCc3EP7P6/qwb7M=";
    sqlite-better-trigram =
      npmPackage "sqlite-better-trigram" "0.0.5"
        "sha256-AxMtoIvZcW57KnjNAV+qTitT53DHaiSLLY0DcpVu5TM=";
    sqlite-better-trigram-linux-x64 =
      npmPackage "sqlite-better-trigram-linux-x64" "0.0.5"
        "sha256-SGY5aRpA0z+zFkMB4PTwBrLGR1pmgo+wreoqeb7a+kA=";
    sqlite3-fts5-html =
      npmPackage "sqlite3-fts5-html" "0.0.6"
        "sha256-5GeGfCStibQZEOKKEqkTvQuKUmegSEjYwJ+72CthNKE=";
    sqlite3-fts5-html-linux-x64 =
      npmPackage "sqlite3-fts5-html-linux-x64" "0.0.6"
        "sha256-eqEBmMFZwZUJY5EHHlph7Bmil6N6BP2ws7uZmzQlYXs=";
  };

  icons = {
    "32x32" = fetchurl {
      url = "https://raw.githubusercontent.com/streetwriters/notesnook/v${version}/apps/desktop/assets/icons/32x32.png";
      hash = "sha256-ZmZPnH6q5dG7y6t+zPYxMqoeg0Rx8Cpg9LAlYgHHGwU=";
    };
    "128x128" = fetchurl {
      url = "https://raw.githubusercontent.com/streetwriters/notesnook/v${version}/apps/desktop/assets/icons/128x128.png";
      hash = "sha256-1TvFxkmvc5ah+fhZYNGdpz1skm1DHDZf7DQrKDnfAkU=";
    };
    "512x512" = fetchurl {
      url = "https://raw.githubusercontent.com/streetwriters/notesnook/v${version}/apps/desktop/assets/icons/512x512.png";
      hash = "sha256-u4u3oHgKDxS7Bdf0iRy33JgP1HkpceJN0Hqs55F2L5o=";
    };
  };
in
stdenv.mkDerivation {
  pname = "notesnook";
  inherit version;
  __structuredAttrs = true;

  dontUnpack = true;

  nativeBuildInputs = [
    unzip
    nodejs
    node-gyp
    python3
    makeWrapper
    copyDesktopItems
  ];

  buildPhase = ''
    runHook preBuild

    # The renderer/UI part of the app, prebuilt upstream.
    unzip -q ${bundle} -d bundle
    mv bundle/apps/desktop/build build
    chmod -R u+w build

    mkdir -p node_modules
    ${lib.concatLines (
      lib.mapAttrsToList (name: src: ''
        mkdir -p node_modules/${name}
        tar xf ${src} -C node_modules/${name} --strip-components=1'') nodeModules
    )}

    # The desktop app runs regexp() in its search queries; the patch upstream
    # ships in apps/desktop/patches adds it to SQLite's compile flags.
    substituteInPlace node_modules/better-sqlite3-multiple-ciphers/deps/defines.gypi \
      --replace-fail "'SQLITE_USE_URI=0'," \
      "'SQLITE_USE_URI=0',
    'SQLITE_ENABLE_REGEXP',"

    # better-sqlite3 ships no prebuilt binary, so it is compiled here against
    # the Electron headers rather than Node's.
    (
      cd node_modules/better-sqlite3-multiple-ciphers
      export PYTHON=${python3}/bin/python3
      # nixpkgs' node-gyp wrapper pins npm_config_nodedir to the nodejs headers,
      # so call its entry point directly to build against Electron's.
      ${nodejs}/bin/node ${node-gyp}/lib/node_modules/node-gyp/bin/node-gyp.js \
        rebuild --release --nodedir=${electron.headers}
    )

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    app=$out/lib/notesnook
    mkdir -p $app/node_modules
    cp -r build $app/build

    # Only what electron-builder's `files` list keeps: the addon itself and the
    # two SQLite extensions the app loads at runtime.
    sqlite=node_modules/better-sqlite3-multiple-ciphers
    install -Dm644 $sqlite/build/Release/better_sqlite3.node \
      $app/node_modules/better-sqlite3-multiple-ciphers/build/Release/better_sqlite3.node
    cp -r $sqlite/lib $sqlite/package.json $app/node_modules/better-sqlite3-multiple-ciphers/
    cp -r node_modules/bindings node_modules/file-uri-to-path \
      node_modules/sqlite-better-trigram node_modules/sqlite-better-trigram-linux-x64 \
      node_modules/sqlite3-fts5-html node_modules/sqlite3-fts5-html-linux-x64 \
      $app/node_modules/

    # Electron reads name/version/main from here; "name" also decides the
    # ~/.config directory, so it matches what the official builds use.
    cat > $app/package.json <<EOF
    {
      "name": "Notesnook",
      "productName": "Notesnook",
      "version": "${version}",
      "description": "Your private note taking space",
      "main": "build/electron.js"
    }
    EOF

    # Running `electron <dir>` leaves app.isPackaged false, which the main
    # process reads as "development" and then waits for vite on :3000.
    makeWrapper ${lib.getExe electron} $out/bin/notesnook \
      --set ELECTRON_IS_DEV 0 \
      --add-flags "$app" \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations}}"

    install -Dm644 ${icons."32x32"} $out/share/icons/hicolor/32x32/apps/notesnook.png
    install -Dm644 ${icons."128x128"} $out/share/icons/hicolor/128x128/apps/notesnook.png
    install -Dm644 ${icons."512x512"} $out/share/icons/hicolor/512x512/apps/notesnook.png

    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "notesnook";
      exec = "notesnook %U";
      icon = "notesnook";
      desktopName = "Notesnook";
      comment = "Your private note taking space";
      categories = [
        "Office"
        "Utility"
      ];
      mimeTypes = [ "x-scheme-handler/nn" ];
      startupWMClass = "Notesnook";
      actions = {
        new-note = {
          name = "New note";
          exec = "notesnook new note";
        };
        new-notebook = {
          name = "New notebook";
          exec = "notesnook new notebook";
        };
        new-reminder = {
          name = "New reminder";
          exec = "notesnook new reminder";
        };
      };
    })
  ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "End-to-end encrypted note taking app";
    longDescription = ''
      Notesnook is a free (as in speech) & open source note taking app focused
      on user privacy & ease of use. To ensure zero knowledge principles,
      Notesnook encrypts everything on your device using XChaCha20-Poly1305 &
      Argon2.
    '';
    homepage = "https://notesnook.com";
    license = lib.licenses.gpl3Only;
    maintainers = with lib.maintainers; [ ];
    mainProgram = "notesnook";
    platforms = [ "x86_64-linux" ];
  };
}
