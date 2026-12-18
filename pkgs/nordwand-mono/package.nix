{
  lib,
  fetchzip,
  stdenvNoCC,
  installFonts,
}:

let
  pname = "nordwand-mono";
  version = "2.0.0";

  releaseAsset =
    asset: hash:
    fetchzip {
      name = asset;
      url = "https://github.com/tywr/Nordwand-Mono/releases/download/${version}/${asset}.zip";
      stripRoot = false;
      inherit hash;
    };
in
stdenvNoCC.mkDerivation {
  inherit pname version;

  srcs = [
    (releaseAsset "NordwandMono-TTF" "sha256-Vm1Ifk/FmiaMge8sRgg/peUFKIfFUtRBRX8PQfyiLV0=")
    (releaseAsset "NordwandMono-OTF" "sha256-83uHZy779hRcSp7I3NcMluWKkKYjjOatFsI00Hre6X4=")
    (releaseAsset "NordwandMono-WOFF2" "sha256-uGMdSTjA8sKvDgkuWuZmUwjgyYCf1e+ElvA7xebdrF4=")
  ];

  sourceRoot = ".";

  nativeBuildInputs = [ installFonts ];

  dontBuild = true;

  # installFonts globs the tree, so the default installPhase (which only runs
  # the font hook) is enough.
  installPhase = ''
    runHook preInstall
    runHook postInstall
  '';

  outputs = [
    "out"
    "webfont"
  ];

  meta = {
    description = "Compact monospace neo-grotesque font designed for developers (and adventurers)";
    homepage = "https://tywr.github.io/Nordwand-Mono";
    downloadPage = "https://github.com/tywr/Nordwand-Mono/releases";
    changelog = "https://github.com/tywr/Nordwand-Mono/releases/tag/${version}";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
    maintainers = with lib.maintainers; [ zendo ];
  };
}
