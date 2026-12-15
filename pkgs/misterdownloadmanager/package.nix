{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  libglvnd,
  vulkan-loader,
  wayland,
  libxkbcommon,
  libx11,
  libxcursor,
  libxi,
  libxrandr,
  fontconfig,
  freetype,
  nix-update-script,
}:

let
  # Loaded with dlopen() rather than linked against: X11/Wayland through winit's
  # dynamic loaders, OpenGL and Vulkan through glow's and wgpu's, so being on
  # LD_LIBRARY_PATH is enough. Without libxkbcommon-x11 the X11 window panics at
  # start.
  graphicsLibs = [
    libglvnd
    vulkan-loader
    wayland
    libxkbcommon
    libx11
    libxcursor
    libxi
    libxrandr
    fontconfig
    freetype
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "misterdownloadmanager";
  version = "0.6.0";
  __structuredAttrs = true;

  # Upstream ships the Linux release only as an AppImage, a .deb, a .rpm and
  # this tarball of the stripped programs; there is no source build here (the
  # tree wants a Rust 1.98 toolchain plus forks of egui, winit, wgpu and
  # librqbit, and BoringSSL).
  src = fetchurl {
    url = "https://github.com/anefzaoui/misterdownloadmanager/releases/download/v${finalAttrs.version}/MisterDownloadManager-${finalAttrs.version}-linux-x86_64.tar.gz";
    hash = "sha256-RKSk10aegcult/e5c/DLYnkdJMwg3GYjC/VoxoW/KJc=";
  };

  # The tarball carries only the one-colour tray icon; the desktop entry's
  # icon comes from the artwork in the repository.
  icon = fetchurl {
    url = "https://raw.githubusercontent.com/anefzaoui/misterdownloadmanager/v${finalAttrs.version}/art/Mister%20Download%20Manager.png";
    hash = "sha256-C9lAOs0IWyu+jIwuvMnwgvq6jQwKZJMnFksOqV131CU=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = [
    stdenv.cc.cc.lib
  ];

  installPhase = ''
    runHook preInstall

    install -Dm755 misterdownloadmanager misterdownloadmanager-cli \
      misterdownloadmanager-mcp misterdownloadmanager-nmhost -t $out/bin

    # The browser extension the app installs into Chrome and Firefox, and the
    # licences, as the .deb lays them out.
    install -Dm644 mdm-firefox.xpi $out/share/misterdownloadmanager/mdm-firefox.xpi
    cp -r extension-chromium $out/share/misterdownloadmanager/extension-chromium
    install -Dm644 ATTRIBUTION.md $out/share/doc/misterdownloadmanager/ATTRIBUTION.md

    install -Dm644 ${finalAttrs.icon} \
      $out/share/icons/hicolor/256x256/apps/misterdownloadmanager.png
    install -Dm644 misterdownloadmanager-symbolic.svg \
      $out/share/icons/hicolor/scalable/apps/misterdownloadmanager-symbolic.svg

    # StartupWMClass is the class every window carries (lib.rs APP_ID), so a
    # pinned window belongs to this entry.
    install -Dm644 /dev/stdin $out/share/applications/misterdownloadmanager.desktop <<'EOF'
    [Desktop Entry]
    Type=Application
    Name=Mister Download Manager
    Comment=Download manager
    Exec=misterdownloadmanager %U
    Icon=misterdownloadmanager
    Terminal=false
    Categories=Network;FileTransfer;
    StartupWMClass=misterdownloadmanager
    MimeType=x-scheme-handler/magnet;application/x-bittorrent;
    Keywords=mdm;idm;download manager;
    EOF

    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/misterdownloadmanager \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath graphicsLibs}
  '';

  # The programs ship stripped; their DWARF would not survive autoPatchelfHook's
  # RPATH rewriting anyway.
  dontStrip = true;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Download manager that speeds downloads up with several connections at once and handles videos and torrents";
    homepage = "https://github.com/anefzaoui/misterdownloadmanager";
    downloadPage = "https://github.com/anefzaoui/misterdownloadmanager/releases";
    changelog = "https://github.com/anefzaoui/misterdownloadmanager/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.gpl3Plus;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    maintainers = with lib.maintainers; [ ];
    mainProgram = "misterdownloadmanager";
  };
})
