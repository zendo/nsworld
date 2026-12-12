{
  lib,
  stdenv,
  fetchurl,
  jq,
  autoPatchelfHook,
  wrapGAppsHook3,
  cairo,
  curl,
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
  version = "1.148.0.4";

  # Releases before the RSCode rename ship as VSRustium-<version>-linux-x64.tar.gz,
  # which is also the name inside product.json (applicationName vsrustium).
  src = fetchurl {
    url = "https://github.com/rokartur/rscode/releases/download/v${finalAttrs.version}/VSRustium-${finalAttrs.version}-linux-x64.tar.gz";
    hash = "sha256-H+sdcFTsdiXVsN5O8q7zSm4TUTahmZmMdCN5vS/qA2c=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    jq
    wrapGAppsHook3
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
  dontWrapGApps = true;

  postPatch = ''
    # The Linux preview has no self-update; drop the feed anyway.
    jq 'del(.updateUrl)' resources/app/product.json > product.json
    mv product.json resources/app/product.json
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/lib
    cp -r . $out/lib/rscode
    ln -s $out/lib/rscode/bin/vsrustium $out/bin/vsrustium

    install -Dm644 com.rokartur.vsrustium.desktop -t $out/share/applications
    install -Dm644 vsrustium.png $out/share/icons/hicolor/512x512/apps/vsrustium.png

    runHook postInstall
  '';

  postFixup = ''
    wrapGApp $out/lib/rscode/vsrustium --suffix PATH : ${lib.makeBinPath [ curl ]}
  '';

  meta = {
    description = "VS Code rebuilt in Rust on GPUI";
    homepage = "https://github.com/rokartur/rscode";
    downloadPage = "https://github.com/rokartur/rscode/releases";
    license = lib.licenses.asl20;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "vsrustium";
  };
})
