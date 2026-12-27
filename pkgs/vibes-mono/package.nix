{
  lib,
  fetchzip,
  stdenvNoCC,
  installFonts,
}:

let
  pname = "vibes-mono";
  version = "1.02";

  releaseAsset =
    asset: hash:
    fetchzip {
      name = asset;
      url = "https://github.com/petolofsson/vibes-mono/releases/download/v${version}/${asset}.zip";
      stripRoot = false;
      inherit hash;
    };
in
stdenvNoCC.mkDerivation {
  inherit pname version;

  # The standard edition and the Nerd Font edition can be installed together.
  srcs = [
    (releaseAsset "VibesMono" "sha256-757aMEpxSfSlhdH/92bVU+0D8rlrePh5bkWKqwqSbbc=")
    (releaseAsset "VibesMonoNerdFont" "sha256-9qy5Z4AMfwhMbXi16Tfb6Rt2j0IGcxvfAW9JWDDzoc4=")
  ];

  sourceRoot = ".";

  nativeBuildInputs = [ installFonts ];

  dontBuild = true;

  installPhase = ''
    runHook preInstall
    runHook postInstall
  '';

  meta = {
    description = "Monospaced family for code in seven weights, built from Martian Mono and Atkinson Hyperlegible Mono";
    homepage = "https://github.com/petolofsson/vibes-mono";
    downloadPage = "https://github.com/petolofsson/vibes-mono/releases";
    changelog = "https://github.com/petolofsson/vibes-mono/releases/tag/v${version}";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
    maintainers = with lib.maintainers; [ zendo ];
  };
}
