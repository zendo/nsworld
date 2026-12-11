{
  lib,
  stdenvNoCC,
  gcc,
  fetchurl,
  autoPatchelfHook,
  makeBinaryWrapper,
  cloudflared,
  vulkan-loader,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "t3code";
  version = "0.1.16-nightly.20261211.6055";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchurl {
    url = "https://github.com/pingdotgg/t3code/releases/download/v${finalAttrs.version}/t3-${finalAttrs.version}-linux-x64.tar.gz";
    hash = "sha256-mUKaKMH9SpVICN/5kTW/Nm9CeJOifCSKm+OPK9qtuRc=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    makeBinaryWrapper
  ];

  buildInputs = [
    gcc.cc.lib
    vulkan-loader
  ];

  # Vendored musl variants are not used on glibc hosts and have no matching
  # interpreter here.
  autoPatchelfIgnoreMissingDeps = [ "libc.musl-x86_64.so.1" ];

  # Stripping the Bun-compiled runtime makes t3 segfault on startup.
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    # t3 resolves node_modules and the web client relative to its own path.
    mkdir -p $out/libexec/t3code
    cp -a . $out/libexec/t3code/
    chmod -R u+w $out/libexec/t3code

    # Without this, T3 Connect downloads a generic cloudflared binary at runtime.
    # Telemetry has no UI toggle, so opt out by default like nixpkgs' t3code.
    makeBinaryWrapper $out/libexec/t3code/t3 $out/bin/t3 \
      --set-default T3CODE_CLOUDFLARED_PATH ${lib.getExe cloudflared} \
      --set-default T3CODE_TELEMETRY_ENABLED false

    runHook postInstall
  '';

  meta = {
    description = "Open-source control plane for coding agents";
    homepage = "https://t3.codes";
    downloadPage = "https://github.com/pingdotgg/t3code/releases";
    changelog = "https://github.com/pingdotgg/t3code/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "t3";
    maintainers = with lib.maintainers; [ zendo ];
  };
})
