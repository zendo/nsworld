{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
  fetchNpmDeps,
  makeWrapper,
  nodejs,
  python3,
  pi-coding-agent,
}:

buildNpmPackage (finalAttrs: {
  pname = "seed-pi-web";
  version = "1.1.3";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "rango886";
    repo = "seed-pi-web";
    tag = "v${finalAttrs.version}";
    hash = "sha256-vkOn9kjiHEFjgnHWoEeydJnMVkkX9NvfIUzSdIrq7v4=";
  };

  npmDeps = fetchNpmDeps {
    inherit (finalAttrs) src;
    hash = "sha256-zNSnHpPVodttUaPyujwXTuasS+OQtbN4eKcLRLAolZk=";
  };

  nativeBuildInputs = [
    makeWrapper
    python3
  ];

  postInstall = ''
    nm="$out/lib/node_modules/seed-pi-web/node_modules"

    # Prebuilt node-pty binaries for other platforms and ag-psd's V8 bytecode
    # cache are dead weight in the store.
    rm -rf "$nm/node-pty/prebuilds" "$nm/ag-psd/.v8-cache"
    find "$nm" -type f \( -name '*.map' -o -name '*.d.ts' \) -delete
    find "$nm" -type d -empty -delete

    # nixpkgs' pi-coding-agent installs the SDK as lib/node_modules/pi-monorepo
    # instead of node_modules/@earendil-works/pi-coding-agent, so expose it at
    # the package name seed-pi-web resolves through NODE_PATH.
    mkdir -p $out/share/pi-sdk/node_modules/@earendil-works
    ln -s ${pi-coding-agent}/lib/node_modules/pi-monorepo \
      $out/share/pi-sdk/node_modules/@earendil-works/pi-coding-agent

    wrapProgram $out/bin/seed-pi-web \
      --prefix PATH : ${lib.makeBinPath [ nodejs pi-coding-agent ]} \
      --prefix NODE_PATH : $out/share/pi-sdk/node_modules
  '';

  meta = {
    description = "Web UI for pi coding agent (RPC mode)";
    homepage = "https://github.com/rango886/seed-pi-web";
    license = lib.licenses.isc;
    platforms = lib.platforms.unix;
    mainProgram = "seed-pi-web";
  };
})
