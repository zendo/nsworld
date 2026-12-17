{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  nix-update-script,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "freebuff";
  version = "0.2.39";
  __structuredAttrs = true;

  # The tarball has no top-level directory.
  sourceRoot = ".";

  src = fetchurl {
    url = "https://github.com/CodebuffAI/codebuff-community/releases/download/freebuff-v${finalAttrs.version}/freebuff-linux-x64.tar.gz";
    hash = "sha256-g4SIA1/Jrw/D8DIIjbQzS1oUk+NHYznmwKRF1IgPoW0=";
  };

  nativeBuildInputs = [ autoPatchelfHook ];

  # Stripping the Bun-compiled runtime makes the binary segfault on startup.
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/libexec/freebuff $out/bin
    cp -a freebuff tree-sitter.wasm $out/libexec/freebuff/
    ln -s $out/libexec/freebuff/freebuff $out/bin/freebuff

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--use-github-releases"
      "--version-regex"
      "freebuff-v(.*)"
    ];
  };

  meta = {
    description = "Free AI coding agent";
    homepage = "https://freebuff.com";
    # https://www.npmjs.com/package/freebuff
    downloadPage = "https://github.com/CodebuffAI/codebuff-community/releases";
    changelog = "https://github.com/CodebuffAI/codebuff-community/releases/tag/freebuff-v${finalAttrs.version}";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "freebuff";
  };
})
