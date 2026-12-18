{
  lib,
  buildGo127Module,
  fetchFromGitHub,
  fetchurl,
  go,
  makeWrapper,
  wrapGAppsHook3,
  gtk3,
  glib,
  gdk-pixbuf,
  cairo,
  pango,
  harfbuzz,
  at-spi2-core,
  fontconfig,
  libepoxy,
  libglvnd,
  libx11,
  wayland,
  gsettings-desktop-schemas,
  hicolor-icon-theme,
  librsvg,
  xdg-utils,
  nix-update-script,
}:

let
  # Embedded as internal/ui/theme/fonts/NewCMMath-Book.otf; upstream's
  # `go tool fetch` normally downloads it, the sandbox cannot.
  mathFont = fetchurl {
    url = "https://raw.githubusercontent.com/typst/typst-assets/94dcb990edb36311ef85162baa26e4a8205e0bf0/files/fonts/NewCMMath-Book.otf";
    hash = "sha256-LqCevJFnseGmbzE5DckX8tQATs/KctUbKAEOSta+zZU=";
  };

  # ICU's word list, which `go tool dictionary` indexes into the embedded
  # internal/text/wordseg/cjk_dictionary.bin.
  cjdict = fetchurl {
    url = "https://raw.githubusercontent.com/unicode-org/icu/release-78.3/icu4c/source/data/brkitr/dictionaries/cjdict.txt";
    hash = "sha256-5z/XIEiYHQzBPp3ENqfqugf/tu/1jIpZ3HXB33RmY6A=";
  };

  # MyGo links nothing: it loads GTK and the rest through purego at run
  # time, and these are looked up by bare soname, so the wrapper supplies
  # their directories. Same set as upstream's nix/desktop-libraries.nix.
  desktopLibraries = [
    at-spi2-core
    cairo
    fontconfig
    gdk-pixbuf
    glib
    gtk3
    harfbuzz
    libepoxy
    libglvnd
    libx11
    pango
    wayland
  ];
in
buildGo127Module (finalAttrs: {
  pname = "incipit";
  version = "1.0.0-alpha.12";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "caelyreth";
    repo = "incipit";
    tag = "v${finalAttrs.version}";
    hash = "sha256-7xOMkL6ea5QpxV+46Qr33ahUbg9HTM5/pIUiu2jKR7k=";
  };

  vendorHash = "sha256-wzUcmNilY3+mjtDttrZNa1HnP6FbF5rfSgFz2p0FWaE=";
  proxyVendor = true;
  env.CGO_ENABLED = 0;

  nativeBuildInputs = [
    makeWrapper
    wrapGAppsHook3
  ];
  buildInputs = [
    gtk3
    gsettings-desktop-schemas
    hicolor-icon-theme
    librsvg
  ];

  # wrapGAppsHook3 would wrap the binary in libexec and that path would
  # become the app id; wrap by hand in postFixup instead, as upstream does.
  dontWrapGApps = true;

  buildPhase = ''
    runHook preBuild

    export HOME="$TMPDIR/home"
    export XDG_CACHE_HOME="$TMPDIR/cache"
    mkdir -p "$HOME" "$XDG_CACHE_HOME"

    install -Dm644 ${mathFont} internal/ui/theme/fonts/NewCMMath-Book.otf
    go tool dictionary -src ${cjdict}

    LD_LIBRARY_PATH="${lib.makeLibraryPath desktopLibraries}" \
      go tool icon assets/profile.icon assets/icon.png

    go tool mygo build -platform linux/${go.GOARCH} -skip-notarize

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    stage=dist/linux-${go.GOARCH}

    install -Dm755 "$stage/incipit" "$out/libexec/incipit/incipit"

    install -Dm644 "$stage/incipit.desktop" \
      "$out/share/applications/incipit.desktop"
    install -Dm644 "$stage/incipit-256x256.png" \
      "$out/share/icons/hicolor/256x256/apps/incipit.png"
    install -Dm644 "$stage/incipit-512x512.png" \
      "$out/share/icons/hicolor/512x512/apps/incipit.png"
    install -Dm644 "$stage/incipit.png" \
      "$out/share/icons/hicolor/512x512@2/apps/incipit.png"

    install -Dm644 LICENSE -t "$out/share/licenses/incipit"
    install -Dm644 internal/ui/theme/fonts/OFL.txt \
      "$out/share/licenses/incipit/Noto-OFL.txt"
    install -Dm644 internal/text/wordseg/LICENSE \
      "$out/share/licenses/incipit/wordseg-LICENSE"
    install -Dm644 internal/text/wordseg/LICENSES/* \
      -t "$out/share/licenses/incipit"

    runHook postInstall
  '';

  postFixup = ''
    makeWrapper "$out/libexec/incipit/incipit" "$out/bin/incipit" \
      "''${gappsWrapperArgs[@]}" \
      --prefix PATH : "${lib.makeBinPath [ xdg-utils ]}" \
      --prefix LD_LIBRARY_PATH : "/run/opengl-driver/lib:${lib.makeLibraryPath desktopLibraries}"
  '';

  # Upstream's tests drive the UI engine against host fonts and a writable
  # session; run `go test ./...` in a desktop session instead.
  doCheck = false;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Local-first native writing workspace";
    homepage = "https://incipit.elm.fm";
    downloadPage = "https://github.com/caelyreth/incipit/releases";
    changelog = "https://github.com/caelyreth/incipit/tree/${finalAttrs.src.tag}/changelogs";
    license = lib.licenses.agpl3Only;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "incipit";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
})
