{
  lib,
  fetchzip,
  stdenvNoCC,
  installFonts,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "paper-mono";
  version = "1.000";

  src = fetchzip {
    url = "https://github.com/paper-design/paper-mono/releases/download/v${finalAttrs.version}/paper-mono-v${finalAttrs.version}.zip";
    hash = "sha256-h5yTJS+Oln2r4HcuHu3gjrw41udw/Uj/rmV/niPfaEg=";
  };

  nativeBuildInputs = [ installFonts ];

  dontBuild = true;

  installPhase = ''
    runHook preInstall
    runHook postInstall
  '';

  outputs = [
    "out"
    "webfont"
  ];

  meta = {
    description = "Monospace typeface by Paper for design and code";
    homepage = "https://paper.design/mono";
    downloadPage = "https://github.com/paper-design/paper-mono/releases";
    changelog = "https://github.com/paper-design/paper-mono/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
    maintainers = with lib.maintainers; [ zendo ];
  };
})
