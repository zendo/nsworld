{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  fontconfig,
  vulkan-loader,
  wayland,
  libX11,
  libxcb,
  libxkbcommon,
  nix-update-script,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "hacbox";
  version = "0.3.2";
  __structuredAttrs = true;

  src = fetchurl {
    url = "https://github.com/hacrubin/HacBox/releases/download/v${finalAttrs.version}/HacBox-v${finalAttrs.version}-linux-x64.tar.gz";
    hash = "sha256-QyFiz6AuZC9ylW4fC1iuBbPky6wcPDtYnprrm1ffVxc=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];

  # Rune loads these at run time through dlopen, so they are not in the ELF.
  buildInputs = [
    stdenv.cc.cc.lib
    fontconfig
    vulkan-loader
    wayland
    libX11
    libxcb
    libxkbcommon
  ];

  installPhase = ''
    runHook preInstall

    # The app looks for resources/ next to the real binary, so the wrapper in
    # bin/ keeps everything under libexec/.
    install -d $out/libexec/hacbox $out/bin
    cp -a hacbox-desktop hacbox-cli resources $out/libexec/hacbox/

    for bin in hacbox-desktop hacbox-cli; do
      makeWrapper $out/libexec/hacbox/$bin $out/bin/$bin \
        --prefix LD_LIBRARY_PATH : "${
          lib.makeLibraryPath [
            fontconfig
            vulkan-loader
            wayland
            libX11
            libxcb
            libxkbcommon
          ]
        }"
    done

    install -Dm644 hacbox.desktop $out/share/applications/hacbox.desktop
    install -Dm644 resources/icons/icon.png $out/share/icons/hicolor/512x512/apps/hacbox.png

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Cross-platform sing-box proxy client";
    homepage = "https://hacrubin.github.io/HacBox/";
    downloadPage = "https://github.com/hacrubin/HacBox/releases";
    changelog = "https://github.com/hacrubin/HacBox/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Plus;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "hacbox-desktop";
  };
})
