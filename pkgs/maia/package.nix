{
  lib,
  rustPlatform,
  fetchFromGitHub,
  makeWrapper,
  fontconfig,
  freetype,
  libx11,
  libxcb,
  libxkbcommon,
  wayland,
  vulkan-loader,
  dbus,
  icu,
  nix-update-script,
}:
let
  # Rune reaches for these with dlopen, so nothing links them and they need a
  # search path at run time.
  dlopenedLibs = [
    fontconfig # system fonts
    freetype # glyph rasterizing
    libx11 # XIM on X11
    libxcb # X11 windows
    libxkbcommon # keymaps, both core and x11
    wayland # Wayland windows
    vulkan-loader # drawing, with a CPU fallback when absent
    dbus # desktop portal, theme, tray
    icu # word and line breaks in Thai, Lao, Khmer, Burmese, CJK
  ];
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "maia";
  version = "0.8.3";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "yappologistic";
    repo = "Maia";
    tag = "v${finalAttrs.version}";
    hash = "sha256-J540v0J8of/H7fVBJtpP3QM833jxCgPrUP1j53boFIg=";
  };

  cargoHash = "sha256-nNsHPt2xp6tgx0VXwdcnCNCro70R+cn60sdRqWtiRS0=";

  nativeBuildInputs = [ makeWrapper ];

  postInstall = ''
    install -Dm644 packaging/io.github.yappologistic.Maia.desktop \
      $out/share/applications/io.github.yappologistic.Maia.desktop
    install -Dm644 assets/maia.png \
      $out/share/icons/hicolor/256x256/apps/io.github.yappologistic.Maia.png
    install -Dm644 packaging/io.github.yappologistic.Maia.metainfo.xml \
      $out/share/metainfo/io.github.yappologistic.Maia.metainfo.xml

    # Lets Maia be the Open and Save dialog for other programs (`maia --set-picker`);
    # xdg-desktop-portal older than 1.20.1 only finds it when the portal file is packaged.
    install -Dm644 /dev/stdin \
      $out/share/xdg-desktop-portal/portals/maia.portal <<'EOF'
[portal]
DBusName=org.freedesktop.impl.portal.desktop.maia
Interfaces=org.freedesktop.impl.portal.FileChooser;
EOF
    install -Dm644 /dev/stdin \
      $out/share/dbus-1/services/org.freedesktop.impl.portal.desktop.maia.service <<EOF
[D-BUS Service]
Name=org.freedesktop.impl.portal.desktop.maia
Exec=$out/bin/maia --portal
EOF

    install -Dm644 LICENSE $out/share/licenses/maia/LICENSE
    install -Dm644 assets/THIRD-PARTY-NOTICES.txt \
      $out/share/licenses/maia/THIRD-PARTY-NOTICES.txt
  '';

  # Upstream's tests are GUI tests that open real windows and run desktop programs.
  doCheck = false;

  postFixup = ''
    wrapProgram $out/bin/maia \
      --argv0 maia \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath dlopenedLibs}
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Fast, keyboard-first file manager";
    homepage = "https://github.com/yappologistic/Maia";
    downloadPage = "https://github.com/yappologistic/Maia/releases";
    changelog = "https://github.com/yappologistic/Maia/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "maia";
  };
})
