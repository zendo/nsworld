{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  qt6,
  nix-update-script,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "rclone-explorer";
  version = "5.5.1";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "Jackpison";
    repo = "RcloneExplorer";
    tag = "v${finalAttrs.version}";
    hash = "sha256-1CM4mRcnz6/eQeIC85ezfpPpn4uLIE8I0CTTh0NzxSw=";
  };

  nativeBuildInputs = [
    cmake
    qt6.wrapQtAppsHook
  ];

  buildInputs = [
    qt6.qtbase
    qt6.qtsvg
  ];

  # Qt 6.12's new QList::append rvalue overload makes the brace-init lists ambiguous.
  patches = [ ./qt612-append.patch ];

  installPhase = ''
    runHook preInstall

    install -Dm755 build/rclone-explorer \
      $out/bin/rclone-explorer

    install -Dm644 $src/packaging/linux/rclone-explorer.desktop \
      $out/share/applications/rclone-explorer.desktop

    install -Dm644 $src/packaging/linux/rclone-explorer.png \
      $out/share/icons/hicolor/512x512/apps/rclone-explorer.png

    install -Dm644 $src/packaging/linux/io.github.jackpison.RcloneExplorer.metainfo.xml \
      $out/share/metainfo/io.github.jackpison.RcloneExplorer.metainfo.xml

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Modern, portable rclone GUI";
    homepage = "https://github.com/Jackpison/RcloneExplorer";
    changelog = "https://github.com/Jackpison/RcloneExplorer/blob/${finalAttrs.src.rev}/CHANGELOG.md";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "rclone-explorer";
  };
})
