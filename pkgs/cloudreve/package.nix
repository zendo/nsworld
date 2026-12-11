{
  lib,
  stdenv,
  fetchurl,
  nix-update-script,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "cloudreve";
  version = "4.20.0";
  __structuredAttrs = true;

  # Upstream builds the frontend from the untagged `cloudreve/frontend`
  # submodule and embeds it into the Go binary, so a source checkout cannot
  # be rebuilt reproducibly. The release tarball is a single static binary.
  src = fetchurl {
    url = "https://github.com/cloudreve/Cloudreve/releases/download/${finalAttrs.version}/cloudreve_${finalAttrs.version}_linux_amd64.tar.gz";
    hash = "sha256-FiSU70oPOI0uiGhKl8wpENSq7uVAruEsQdqhC2j23WQ=";
  };

  # The release tarball puts files at the archive root; unpack into a
  # subdirectory so stdenv has a source root.
  unpackPhase = ''
    runHook preUnpack
    mkdir -p source
    tar xf $src -C source
    runHook postUnpack
  '';
  sourceRoot = "source";

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    install -Dm755 cloudreve $out/bin/cloudreve
    install -Dm644 LICENSE $out/share/doc/cloudreve/LICENSE

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Self-hosted file management and sharing system";
    homepage = "https://github.com/cloudreve/Cloudreve";
    changelog = "https://github.com/cloudreve/Cloudreve/releases/tag/${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    maintainers = with lib.maintainers; [ ];
    mainProgram = "cloudreve";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
  };
})
