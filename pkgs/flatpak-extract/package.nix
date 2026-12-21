{
  lib,
  stdenvNoCC,
  makeWrapper,
  ostree,
}:

stdenvNoCC.mkDerivation {
  pname = "flatpak-extract";
  version = "0";
  __structuredAttrs = true;

  dontUnpack = true;

  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    install -Dm755 ${./flatpak-extract.sh} $out/bin/flatpak-extract
    wrapProgram $out/bin/flatpak-extract \
      --prefix PATH : ${lib.makeBinPath [ ostree ]}
  '';

  meta = {
    description = "Shell script for extracting .flatpak files";
    platforms = lib.platforms.linux;
    mainProgram = "flatpak-extract";
  };
}
