{
  lib,
  stdenv,
  fetchurl,
  makeWrapper,
  ffmpeg,
  ffmpegthumbnailer,
  librsvg,
  poppler-utils,
  glib,
  xdg-utils,

  # lsd shells out to whatever thumbnail and opener helpers it finds on the
  # PATH. On by default because without them videos, PDFs and themed folder
  # icons have no thumbnails and opening a file does nothing; turn it off to
  # keep the closure small.
  withThumbnailers ? true,
}:

# lsd is shipped as a static musl binary by upstream, and building it from
# source means compiling ~395 crates in a single sandboxed derivation (15
# minutes per change, no shared cache). The release tarball is the same
# program, so it is unpacked here instead.
#
# `lsd --update` and `lsd --uninstall` still try to write next to the binary;
# the store is read-only, so they fail harmlessly.
stdenv.mkDerivation (finalAttrs: {
  pname = "lsd";
  version = "0.1.30";

  src = fetchurl {
    url = "https://github.com/vkpdeveloper/lsd/releases/download/v${finalAttrs.version}/lsd-x86_64-unknown-linux-musl.tar.gz";
    hash = "sha256-PJ0EatjimZvasXZr6RLmR3W8kjsNqaBvS3Mazjs+NgA=";
  };

  # The tarball holds `lsd` and `LICENSE` at its root, with no directory.
  sourceRoot = ".";
  dontConfigure = true;
  dontBuild = true;

  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    runHook preInstall

    install -Dm755 lsd $out/bin/lsd
    install -Dm644 LICENSE $out/share/licenses/lsd/LICENSE

    runHook postInstall
  '';

  postInstall = lib.optionalString withThumbnailers ''
    wrapProgram $out/bin/lsd \
      --suffix PATH : ${
        lib.makeBinPath [
          ffmpeg
          ffmpegthumbnailer
          librsvg
          poppler-utils
          glib
          xdg-utils
        ]
      }
  '';

  meta = {
    description = "File manager for the terminal, with thumbnails, a preview pane and Quick Look";
    homepage = "https://lsd.today";
    downloadPage = "https://github.com/vkpdeveloper/lsd/releases";
    changelog = "https://github.com/vkpdeveloper/lsd/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    mainProgram = "lsd";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    maintainers = with lib.maintainers; [ zendo ];
  };
})
