{
  lib,
  buildGo127Module,
  fetchFromGitHub,
  fetchurl,
  go,
  makeWrapper,
  cairo,
  fontconfig,
  glib,
  harfbuzz,
  libxkbcommon,
  pango,
  vulkan-loader,
  wayland,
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

  # Etch loads these through purego at run time, looked up by bare soname,
  # so the wrapper supplies their directories. Same set as upstream's
  # nix/desktop-libraries.nix.
  desktopLibraries = [
    cairo
    fontconfig
    glib
    harfbuzz
    libxkbcommon
    pango
    vulkan-loader
    wayland
  ];
in
buildGo127Module (finalAttrs: {
  pname = "incipit";
  version = "1.0.0-alpha.19";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "caelyreth";
    repo = "incipit";
    tag = "v${finalAttrs.version}";
    hash = "sha256-M7HWudXduX8d1Qbe0d5Sk/K0TpHs/W8H70DHg852R94=";
  };

  vendorHash = "sha256-10pNOH7pc/DHW7MB8ztnChOcdxAa3WjMOhnifT8cGzI=";
  proxyVendor = true;
  env.CGO_ENABLED = 0;

  nativeBuildInputs = [ makeWrapper ];
  buildInputs = desktopLibraries;

  buildPhase = ''
    runHook preBuild

    export HOME="$TMPDIR/home"
    export XDG_CACHE_HOME="$TMPDIR/cache"
    mkdir -p "$HOME" "$XDG_CACHE_HOME"

    install -Dm644 ${mathFont} internal/ui/theme/fonts/NewCMMath-Book.otf
    go tool dictionary -src ${cjdict}

    LD_LIBRARY_PATH="${lib.makeLibraryPath desktopLibraries}" \
      go tool icon assets/profile.icon assets/icon.png

    go run ekesti.dev/etch/cmd/etch build --bundle --platform linux/${go.GOARCH}

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    stage=dist/linux-${go.GOARCH}

    install -Dm755 "$stage/incipit" "$out/libexec/incipit/incipit"

    install -Dm644 "$stage/incipit.desktop" \
      "$out/share/applications/incipit.desktop"
    install -Dm644 "$stage/incipit.png" \
      "$out/share/icons/hicolor/1024x1024/apps/incipit.png"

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
      --prefix PATH : "${lib.makeBinPath [ fontconfig.bin xdg-utils ]}" \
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
