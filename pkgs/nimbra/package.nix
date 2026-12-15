{
  lib,
  stdenvNoCC,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  wrapGAppsHook3,
  cairo,
  fontconfig,
  freetype,
  gdk-pixbuf,
  glib,
  gtk3,
  libglvnd,
  libsoup_3,
  libx11,
  libxfixes,
  libxkbcommon,
  libxcb,
  openssl,
  vulkan-loader,
  webkitgtk_4_1,
  nix-update-script,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "nimbra";
  version = "0.1.64";
  __structuredAttrs = true;

  src = fetchurl {
    url = "https://github.com/nimbra-mail/desktop/releases/download/v${finalAttrs.version}/nimbra_${finalAttrs.version}_amd64.deb";
    hash = "sha256-m5oWLqYVW0Z0yYSpenghvWHmZTMsv7Q6dw1SuqltF3s=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    wrapGAppsHook3
  ];

  buildInputs = [
    cairo
    fontconfig
    freetype
    gdk-pixbuf
    glib
    gtk3
    libsoup_3
    libxcb
    libxkbcommon
    openssl
    webkitgtk_4_1
  ];

  # GPUI takes libvulkan for drawing and libEGL for its software fallback, and the
  # email editor's X11 bindings take libX11 and libXfixes; all five are dlopened.
  runtimeDependencies = [
    libglvnd
    libx11
    libxfixes
    vulkan-loader
  ];

  # The .deb's /etc entry is an apt source for Nimbra's own repository, which only
  # apt would read; updates here come with the flake.
  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -a usr/bin usr/share $out/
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
    '';
    homepage = "https://nimbra.me";
    downloadPage = "https://github.com/nimbra-mail/desktop/releases";
    changelog = "https://github.com/nimbra-mail/desktop/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "nimbra";
  };
})
