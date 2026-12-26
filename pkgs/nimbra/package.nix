{
  lib,
  stdenvNoCC,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  wrapGAppsHook3,
  at-spi2-core,
  atk,
  expat,
  fontconfig,
  freetype,
  glib,
  glib-networking,
  harfbuzz,
  lcms2,
  libdrm,
  libepoxy,
  libgbm,
  libgcrypt,
  libglvnd,
  libpng,
  libseccomp,
  libsoup_3,
  libtasn1,
  libwebp,
  libx11,
  libxcb,
  libxfixes,
  libxkbcommon,
  openssl,
  sqlite,
  vulkan-loader,
  wayland,
  xz,
  zlib,
  nix-update-script,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "nimbra";
  version = "0.1.87";
  __structuredAttrs = true;

  src = fetchurl {
    url = "https://github.com/nimbra-mail/desktop/releases/download/v${finalAttrs.version}/nimbra_${finalAttrs.version}_amd64.deb";
    hash = "sha256-qQuzPyO+Qdk4Meo7mhElyTIX+P1D5rf13flC7djuHVA=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    wrapGAppsHook3
  ];

  # WPE WebKit ships inside the .deb (usr/lib/nimbra) with the wide libraries it needs
  # bundled too; these are what it still takes from the system.
  buildInputs = [
    atk
    at-spi2-core
    expat
    fontconfig
    freetype
    glib
    glib-networking
    harfbuzz
    lcms2
    libdrm
    libepoxy
    libgbm
    libgcrypt
    libpng
    libseccomp
    libsoup_3
    libtasn1
    libwebp
    libxcb
    libxkbcommon
    openssl
    sqlite
    xz
    zlib
  ];

  # GPUI takes libvulkan for drawing and libEGL for its software fallback, connects to
  # libwayland-client in a Wayland session, its X11 bindings take libX11 and libXfixes,
  # and WebKit's GPU process takes libGLESv2; all of them are dlopened.
  runtimeDependencies = [
    libglvnd
    libx11
    libxfixes
    vulkan-loader
    wayland
  ];

  # The .deb's /etc entries (an apt source for Nimbra's own repository, an AppArmor
  # profile) only mean something on Ubuntu; updates here come with the flake.
  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -a usr/. $out/
    runHook postInstall
  '';

  # Both binaries ship stripped, and wrapper scripts keep them next to each other
  # because nimbra-mcp finds Nimbra by looking beside its own executable.
  dontStrip = true;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Native, keyboard-first email client for Gmail, Microsoft, IMAP and JMAP";
    longDescription = ''
      Nimbra is an email client written in Rust and drawn on the GPU with GPUI. It
      keeps mail in an encrypted local store, offers Gmail's split inbox, snooze and
      reminders, and binds every action to one key.

      Its WebKit (WPE) sandbox runs /usr/bin/bwrap and /usr/bin/xdg-dbus-proxy, which
      only exist on FHS systems or with envfs; without them Nimbra falls back to its
      own reader and plain composer.
    '';
    homepage = "https://nimbra.me";
    downloadPage = "https://github.com/nimbra-mail/desktop/releases";
    changelog = "https://github.com/nimbra-mail/desktop/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Plus;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "nimbra";
  };
})
