{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  aws-lc,
  sqlite,
  dbus,
  libGL,
  libx11,
  libxcb,
  libxcursor,
  libxi,
  libxkbcommon,
  libxrender,
  vulkan-loader,
  wayland,
  wqy_microhei,
  nix-update-script,
}:

let
  # eframe/glutin/winit dlopen these at runtime, so they need an RPATH entry.
  runtimeDeps = [
    dbus
    libGL
    libx11
    libxcb
    libxcursor
    libxi
    libxkbcommon
    libxrender
    vulkan-loader
    wayland
  ];
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "vproxy";
  version = "1.17.10";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "mateo-ki";
    repo = "vproxy";
    tag = "v${finalAttrs.version}";
    hash = "sha256-/Zj6+bnRTPGn1aYN8g2xkUYfZ7muX7RfvgCo69hUWs8=";
  };

  cargoHash = "sha256-F0YIa4O3KRADLQvGfkHmLWIp7ltK9Nn2bdAbzWSMaC0=";

  nativeBuildInputs = [
    pkg-config
  ];

  buildInputs = [
    aws-lc
    sqlite # libsqlite3-sys links the system library
  ];

  # The suite needs a display and downloads proxy kernels.
  doCheck = false;

  # Upstream only scans /usr/share/fonts and ~/.local/share/fonts, which do not
  # exist on NixOS; add a bundled CJK font to the fixed candidate list.
  postPatch = ''
    substituteInPlace src/gui/fonts.rs \
      --replace-fail '"/usr/share/fonts/truetype/wqy/wqy-microhei.ttc",' \
        '"/usr/share/fonts/truetype/wqy/wqy-microhei.ttc", "${wqy_microhei}/share/fonts/truetype/wqy-microhei.ttc",'
  '';

  postInstall = ''
    install -Dm644 packaging/linux/vproxy.desktop -t $out/share/applications
    for size in 16 32 48 256; do
      install -Dm644 assets/app-icon-$size.png \
        $out/share/icons/hicolor/''${size}x''${size}/apps/vproxy.png
    done
  '';

  postFixup = ''
    patchelf --add-rpath ${lib.makeLibraryPath runtimeDeps} $out/bin/vproxy
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Modern cross-platform proxy workstation with desktop GUI, multi-core compilers and HTTP API";
    homepage = "https://github.com/mateo-ki/vproxy";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "vproxy";
  };
})
