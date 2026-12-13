{
  lib,
  stdenvNoCC,
  makeWrapper,
  bash,
  coreutils,
  findutils,
  gnugrep,
  gnutar,
  gzip,
  jq,
  util-linux,
  kdePackages,
}:

stdenvNoCC.mkDerivation {
  pname = "kde-backup";
  version = "0-unstable-2026-12-13";

  src = ./.;

  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    runHook preInstall

    install -Dm755 kde-backup.sh $out/bin/kde-backup
    install -Dm644 categories.tsv $out/share/kde-backup/categories.tsv

    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/kde-backup \
      --set-default KDE_BACKUP_CATEGORIES "$out/share/kde-backup/categories.tsv" \
      --prefix PATH : ${
        lib.makeBinPath [
          bash
          coreutils
          findutils
          gnugrep
          gnutar
          gzip
          jq
          util-linux
          kdePackages.kdialog
        ]
      }
  '';

  meta = {
    description = "Minimal KDE config backup and restore tool (CLI + kdialog GUI)";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "kde-backup";
  };
}
