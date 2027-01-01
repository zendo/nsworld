{
  lib,
  buildGo127Module,
  buildNpmPackage,
  fetchFromGitHub,
  fetchNpmDeps,
  makeWrapper,
  wrapGAppsHook3,
  mpv-unwrapped,
  mediainfo,
  gtk3,
  webkitgtk_4_1,
  glib,
  wayland,
  libGL,
  vulkan-loader,
  libx11,
  libxext,
  libxfixes,
  libxrandr,
  libxcb,
  libdrm,
  libgbm,
  alsa-lib,
  libpulseaudio,
  libayatana-appindicator,
  fontconfig,
  xdg-utils,
  nix-update-script,
}:

let
  # nixpkgs mpv-unwrapped matches upstream's version (0.42.0, libplacebo 7.387.0),
  # but has no patch for opening Blu-ray discs over HTTP. Network Blu-ray
  # menus won't work, so skip the patch and use the cached nixpkgs build.
  runtimeLibs = [
    gtk3
    webkitgtk_4_1
    glib
    wayland
    libGL
    vulkan-loader
    libx11
    libxext
    libxfixes
    libxrandr
    libxcb
    libdrm
    libgbm
    alsa-lib
    libpulseaudio
    libayatana-appindicator
    fontconfig
  ];
in
buildGo127Module (finalAttrs: {
  pname = "myplayergo";
  version = "0.2.5";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "WhiteBr1ck";
    repo = "MyPlayerGO";
    tag = "v${finalAttrs.version}";
    hash = "sha256-NkBFc1iTYvzmkknn44SKDE6yIhDz6MRqpSURsPnH3bA=";
  };

  vendorHash = "sha256-dcsufvf2W9iJF2ZMx8JXk5hjoI4QofROp1kII0W5FJ4=";
  subPackages = [ "cmd/myplayergo" ];
  env.CGO_ENABLED = 0;

  # The Go binary embeds frontend/dist, which upstream builds with npm.
  frontend = buildNpmPackage {
    pname = "myplayergo-frontend";
    inherit (finalAttrs) version src;
    __structuredAttrs = true;
    sourceRoot = "${finalAttrs.src.name}/frontend";

    npmDeps = fetchNpmDeps {
      inherit (finalAttrs) src;
      sourceRoot = "${finalAttrs.src.name}/frontend";
      hash = "sha256-Vhbserygre2HHoveVM1GrmB6pbPfTP3lCPa9Fnj6KmQ=";
    };

    installPhase = ''
      runHook preInstall
      mkdir -p "$out"
      cp -r dist "$out/dist"
      runHook postInstall
    '';
  };

  nativeBuildInputs = [
    makeWrapper
    wrapGAppsHook3
  ];

  # The app expects a portable folder or an installed copy (MyPlayerGO.installed)
  # beside its binary; the latter puts user data in $XDG_DATA_HOME/MyPlayerGO.
  dontWrapGApps = true;

  preBuild = ''
    mkdir -p frontend/dist
    cp -r ${finalAttrs.frontend}/dist/. frontend/dist/
  '';

  ldflags = [
    "-s"
    "-w"
    "-X=github.com/WhiteBr1ck/MyPlayerGO/internal/buildinfo.Version=${finalAttrs.version}"
  ];

  postInstall = ''
    mkdir -p "$out/libexec/myplayergo"
    mv "$out/bin/myplayergo" "$out/libexec/myplayergo/myplayergo"
    touch "$out/libexec/myplayergo/MyPlayerGO.installed"

    for size in 16 24 32 48 64 96 128 256; do
      install -Dm644 "assets/brand/icon/icon-$size.png" \
        "$out/share/icons/hicolor/''${size}x''${size}/apps/myplayergo.png"
    done
    install -Dm644 build/linux/myplayergo.desktop \
      "$out/share/applications/myplayergo.desktop"

    install -Dm644 LICENSE THIRD_PARTY_NOTICES.md -t "$out/share/licenses/myplayergo"
  '';

  postFixup = ''
    makeWrapper "$out/libexec/myplayergo/myplayergo" "$out/bin/myplayergo" \
      --prefix LD_LIBRARY_PATH : "/run/opengl-driver/lib:${lib.makeLibraryPath runtimeLibs}" \
      --prefix PATH : "${
        lib.makeBinPath [
          mpv-unwrapped
          mediainfo
          fontconfig.bin
          xdg-utils
        ]
      }" \
      "''${gappsWrapperArgs[@]}"
  '';

  # Tests need a display and network.
  doCheck = false;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Desktop media player and poster-wall library built on mpv";
    homepage = "https://myplayergo.whitebr1ck.com/";
    downloadPage = "https://github.com/WhiteBr1ck/MyPlayerGO/releases";
    license = lib.licenses.gpl3Plus;
    mainProgram = "myplayergo";
    platforms = [ "x86_64-linux" ];
  };
})
