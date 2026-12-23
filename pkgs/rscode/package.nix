{
  lib,
  stdenv,
  fetchurl,
  jq,
  autoPatchelfHook,
  cairo,
  glib,
  glib-networking,
  gtk3,
  libx11,
  libxcb,
  libxkbcommon,
  openssl,
  sqlite,
  vulkan-loader,
  wayland,
  webkitgtk_4_1,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "rscode";
  version = "1.151.0.5";

  src = fetchurl {
    url = "https://github.com/rokartur/rscode/releases/download/v${finalAttrs.version}/RSCode-${finalAttrs.version}-linux-x64.tar.gz";
    hash = "sha256-+OLbg0r/c0Nv2nEWpTtcMIuAMQAE/lPcomkkTOGHOkM=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    jq
  ];

  buildInputs = [
    cairo
    glib
    glib-networking
    gtk3
    libx11
    libxcb
    libxkbcommon
    openssl
    sqlite
    stdenv.cc.cc.lib
    webkitgtk_4_1
  ];

  runtimeDependencies = [
    wayland
    vulkan-loader
  ];

  # Symbols in the release binary carry the backtraces the port relies on.
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    # The Linux preview has no self-update; drop the feed anyway.
    jq 'del(.updateUrl)' resources/app/product.json > product.json
    mv product.json resources/app/product.json

    mkdir -p $out/bin $out/lib
    cp -r . $out/lib/rscode
    ln -s $out/lib/rscode/rscode $out/bin/rscode

    install -Dm644 com.rokartur.rscode.desktop -t $out/share/applications
    install -Dm644 rscode.png $out/share/icons/hicolor/512x512/apps/rscode.png

    runHook postInstall
  '';

  meta = {
    description = "VS Code rebuilt in Rust on GPUI";
    homepage = "https://github.com/rokartur/rscode";
    downloadPage = "https://github.com/rokartur/rscode/releases";
    license = lib.licenses.asl20;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "rscode";
  };
})
