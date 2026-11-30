{
  lib,
  stdenv,
  fetchurl,
  fetchFromGitHub,
  rustPlatform,
  pkg-config,
  wrapGAppsHook3,
  gtk3,
  webkitgtk_4_1,
  glib-networking,
  gnutar,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "kiri";
  version = "0.3.0";

  src = fetchFromGitHub {
    owner = "libracoder";
    repo = "kiri";
    tag = "v${finalAttrs.version}";
    hash = "sha256-RvsXq2+gjdurKKVJMWbGVlhn3ZtINFjI5rzS/YyJ0iQ=";
  };

  cargoHash = "sha256-uHPhXxtiXKwUa3I53WFzuiG+Fc52SHdQpAZ/AjPNdkQ=";

  # 0.3.0 builds with Kiri Forge, a standalone prebuilt engine the daemon
  # finds beside its own binary. The release packages bundle it; the pins
  # (version and both SHA-256s) are upstream's, in
  # crates/kiri/src/cli_pins.rs. Without it the engine downloads Forge into
  # /var/lib/kiri/forge at the first build.
  kiri-forge = fetchurl {
    url = "https://download.runkiri.com/forge/${finalAttrs.forgeVersion}/kiri-forge-${finalAttrs.forgeVersion}-linux-${finalAttrs.forgeArch}.tar.gz";
    hash = finalAttrs.forgeHash;
  };

  forgeVersion = "0.1.1";
  forgeArch = if stdenv.hostPlatform.isAarch64 then "aarch64" else "x86_64";
  forgeHash =
    if stdenv.hostPlatform.isAarch64 then
      "sha256-k8kxTmeKQx+MkRv83Z/WrRQwiSkuPSNXthNt67Ryv6k="
    else
      "sha256-uNoEV8TcWj15QyfnHol00GAKoOIl9m7WjCjcWQ2/euc=";

  # The tag carries no version: upstream's release build writes it into
  # [workspace.package] (RELEASES.md), so a bare checkout builds as 0.0.0.
  postPatch = ''
    substituteInPlace Cargo.toml \
      --replace-fail 'version = "0.0.0"' 'version = "${finalAttrs.version}"'
  '';

  nativeBuildInputs = [
    pkg-config
    wrapGAppsHook3
  ];

  buildInputs = [
    gtk3
    webkitgtk_4_1
    glib-networking
  ];

  cargoBuildFlags = [
    "-p"
    "kiri"
    "-p"
    "kiri-init"
  ];
  # Upstream builds the static engine and a separate GTK window; in Nix the
  # engine is not static anyway, so one binary carries both.
  buildFeatures = [ "kiri/window" ];

  # Upstream's tests boot containers and a VM.
  doCheck = false;

  postInstall = ''
    install -Dm644 contrib/linux/kiri.desktop $out/share/applications/kiri.desktop
    substituteInPlace $out/share/applications/kiri.desktop \
      --replace-fail '/usr/lib/kiri/kiri-window ui' 'kiri ui' \
      --replace-fail '/usr/share/icons/hicolor/scalable/apps/kiri.svg' 'kiri'

    for size in 16 32 64 128 256 512; do
      install -Dm644 brand/icon/png/kiri-app-icon-$size.png \
        $out/share/icons/hicolor/''${size}x''${size}/apps/kiri.png
    done
    install -Dm644 brand/icon/kiri-app-icon.svg \
      $out/share/icons/hicolor/scalable/apps/kiri.svg

    # Beside kiri, where the engine looks for it; `kfg` is Forge's short name.
    ${lib.getExe gnutar} --extract --gzip --file ${finalAttrs.kiri-forge} --directory $out/bin kiri-forge
    chmod 0755 $out/bin/kiri-forge
    ln -s kiri-forge $out/bin/kfg
  '';

  meta = {
    description = "Tiny, fast container runtime that speaks the Docker Engine API";
    homepage = "https://runkiri.com";
    license = lib.licenses.asl20;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "kiri";
  };
})
