{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  dpkg,
  makeWrapper,
  patchelf,
  alsa-lib,
  dav1d,
  fontconfig,
  glib,
  gst_all_1,
  icu,
  libheif,
  libpulseaudio,
  libsecret,
  libx11,
  libxcb,
  libxkbcommon,
  nix-update-script,
  vulkan-loader,
  wayland,
}:

let
  # Everything here is dlopened rather than linked, so the ELF headers only
  # name libc/libm/libdl/libpthread.
  runtimeLibs = [
    alsa-lib
    dav1d # AVIF decoding
    fontconfig
    (lib.getLib glib) # the gstreamer stack
    (lib.getLib gst_all_1.gstreamer) # media playback
    (lib.getLib gst_all_1.gst-plugins-base)
    icu # text shaping
    (lib.getLib libheif)
    libpulseaudio # microphone capture
    libsecret # the CLI's credential store
    libx11
    libxcb
    libxkbcommon # including libxkbcommon-x11 for X11 keymaps
    stdenv.cc.cc.lib # the Bun runtime's embedded libraries
    vulkan-loader
    wayland
  ];

  gstPlugins = lib.makeSearchPathOutput "lib" "lib/gstreamer-1.0" [
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
    gst_all_1.gst-plugins-bad
    gst_all_1.gst-libav
  ];
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "opencode-desktop";
  version = "2.6.4";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchurl {
    url = "https://github.com/anomalyco/opencode/releases/download/v${finalAttrs.version}/opencode-desktop-linux-amd64.deb";
    hash = "sha256-p4wTdXNj6WHIWhHKVVD6597V9Kpi3pt6i57JqRCywBE=";
  };

  nativeBuildInputs = [
    dpkg
    makeWrapper
    patchelf
  ];

  # The desktop binary finds the bundled server at ../share/opencode next to
  # $out/bin, which is the layout the .deb already uses.
  installPhase = ''
    runHook preInstall
    cp -a usr/. $out/
    substituteInPlace $out/share/applications/*.desktop \
      --replace-fail "/usr/bin/opencode" "opencode"

    # Bun's standalone executable misbehaves once patchelf gives it more than a
    # very short RUNPATH, so the libraries go through LD_LIBRARY_PATH instead.
    mv $out/bin/opencode $out/bin/opencode.real
    mv $out/share/opencode/opencode-cli $out/share/opencode/opencode-cli.real
    chmod u+w $out/bin/opencode.real $out/share/opencode/opencode-cli.real

    makeWrapper $out/bin/opencode.real $out/bin/opencode \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeLibs}" \
      --prefix GST_PLUGIN_SYSTEM_PATH_1_0 : "${gstPlugins}" \
      --set-default OPENCODE_DISABLE_AUTOUPDATE 1

    makeWrapper $out/share/opencode/opencode-cli.real $out/share/opencode/opencode-cli \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeLibs}"
    runHook postInstall
  '';

  postFixup = ''
    patchelf --set-interpreter ${lib.escapeShellArg stdenv.cc.bintools.dynamicLinker} \
      $out/bin/opencode.real $out/share/opencode/opencode-cli.real
  '';

  # The desktop binary ships stripped, and stripping the Bun-compiled CLI
  # breaks the embedded libraries it extracts at startup.
  dontStrip = true;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "OpenCode native desktop client";
    homepage = "https://opencode.ai";
    downloadPage = "https://github.com/anomalyco/opencode/releases";
    changelog = "https://github.com/anomalyco/opencode/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "opencode";
  };
})
