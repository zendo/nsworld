{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  makeWrapper,
  nix-update-script,
  quickshell,
  python3,
  wl-clipboard,
  libnotify,
  pipewire,
  pulseaudio,
  qt6,
  kdePackages,
  libqalculate,
  ddcutil,
  brightnessctl,
  tesseract,
  imagemagick,
  flatpak,
  systemd,
  glib,
  dbus,
  util-linux,
  coreutils,
  glibc,
  bash,
  sound-theme-freedesktop,
}:

let
  # scripts/*.py read KDE state through GObject introspection.
  python = python3.withPackages (ps: [ ps.pygobject3 ]);

  # scripts/read-text.sh reads whatever `tesseract --list-langs` reports, and the
  # languages come from TESSDATA_PREFIX: tesseract honours that variable, and
  # nixpkgs only sets its own with --set-default, so the session value wins.
  # enableLanguages = [ ] is how nixpkgs hands out the bare binary; asking for
  # any language list would also make the build insist on eng.traineddata.
  tesseractNoData = tesseract.override { enableLanguages = [ ]; };

  # The few things Eidos reads from the system by absolute path, the way Arch
  # lays them out. Named here so the substitutions below stay readable.
  emojiDict = "${kdePackages.plasma-desktop}/share/plasma/emoji/en.dict";
  shutterSound = "${sound-theme-freedesktop}/share/sounds/freedesktop/stereo/camera-shutter.oga";
  lockScreenShell = "${kdePackages.plasma-desktop}/share/plasma/shells/org.kde.plasma.desktop";
  qalc = lib.getExe libqalculate;
  # Arch keeps the dynamic loader in /usr/lib, which is why upstream lets qalc
  # execute there; here it lives in glibc's own directory.
  loaderDir = "${glibc}/lib";

  # Commands Eidos starts by name; nothing is compiled, so these are the whole
  # runtime. The KDE ones come from the same tree Plasma is built from.
  runtimeDeps = [
    quickshell # qs, used by scripts/eidos.sh
    bash # the helper scripts, and the `sh -c` snippets in the QML
    python
    wl-clipboard
    libnotify
    pipewire
    pulseaudio
    qt6.qttools # qdbus6
    kdePackages.kconfig # kreadconfig6, kwriteconfig6
    kdePackages.kservice # kbuildsycoca6
    kdePackages.spectacle
    kdePackages.kdialog
    kdePackages.libkscreen # kscreen-doctor
    kdePackages.plasma-workspace # plasma-apply-wallpaperimage
    libqalculate
    ddcutil
    brightnessctl
    tesseractNoData
    imagemagick
    flatpak
    systemd
    glib
    dbus
    util-linux
    coreutils
  ];
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "eidos";
  version = "1.5.1";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "Appaxaap";
    repo = "Eidos";
    tag = "v${finalAttrs.version}";
    hash = "sha256-/ZECb9AZEMDKylQmNvKaHxyYEqDSYslgqMnPNxbWOeQ=";
  };

  nativeBuildInputs = [ makeWrapper ];

  # Eidos is written for Arch and its /usr; without these the emoji picker, the
  # shutter sound, the calculator and the lock screen installer stop working.
  postPatch = ''
    substituteInPlace scripts/emoji.py \
      --replace-fail '"/usr/share/plasma/emoji/en.dict"' '"${emojiDict}"'

    # Both the notification list and the notch's sound picker play it.
    substituteInPlace services/Notifications.qml modules/notch/SettingsNotchView.qml \
      --replace-fail '"/usr/share/sounds/freedesktop/stereo/camera-shutter.oga"' \
      '"${shutterSound}"'

    # qalc runs under landlock rules that name what it may execute: the loader
    # under /usr/lib, and itself. Without the first, setpriv refuses to start it.
    substituteInPlace modules/launcher/CalculatorService.qml \
      --replace-fail '/usr/lib' '${loaderDir}' \
      --replace-fail '/usr/bin/qalc' '${qalc}'

    substituteInPlace scripts/install-lockscreen.sh \
      --replace-fail '/usr/share/plasma/shells/org.kde.plasma.desktop' '${lockScreenShell}'

    # scripts/eidos.sh drives a running shell over IPC. It finds qs on PATH in
    # the service, but KDE runs the script from the shortcuts, where quickshell
    # is not installed, so name the binary instead.
    substituteInPlace scripts/eidos.sh \
      --replace-fail 'qs -p' '${quickshell}/bin/qs -p' \
      --replace-fail 'root="$(dirname "$(dirname "$(realpath "$0")")")"' \
      'root="''${XDG_DATA_HOME:-$HOME/.local/share}/eidos/shell"; [ -f "$root/shell.qml" ] || root="$(dirname "$(dirname "$(realpath "$0")")")"'

    # systemd-run gets --expand-environment=no, so a desktop entry's field codes
    # reach the app as literal arguments. Programs that take a file or a link
    # then choke on "%U": sonora answers with its usage text and exits 2.
    substituteInPlace services/Launch.qml \
      --replace-fail 'Array.from(command))' \
      'Array.from(command).filter(arg => !/^%[fFuUdDnNickv]$/.test(arg)))'
  '';

  # Plain QML and helper scripts; quickshell reads the tree as it is.
  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/share/eidos
    cp -R shell.qml modules services ui scripts sounds lockscreen $out/share/eidos/
    # Settings shows this instead of "development" outside a git clone.
    echo ${finalAttrs.version} > $out/share/eidos/version

    # Arch ships Qt 6 as qdbus6 next to Qt 5's qdbus; Qt here installs the
    # unsuffixed name, but Eidos and its scripts ask for qdbus6.
    ln -s ${qt6.qttools}/bin/qdbus $out/bin/qdbus6

    runHook postInstall
  '';

  # The config path is only known at run time, so this is a script and not
  # --add-flags. Quickshell names a shell's state directory after that path and
  # a store path changes on every rebuild, hence EIDOS_SHELL_PATH: the service
  # points it at a symlink of its own, so pins and settings survive updates.
  # -n: one Eidos at a time, like the upstream systemd unit.
  postFixup = ''
    makeWrapper ${quickshell}/bin/qs $out/bin/.eidos-qs \
      --prefix PATH : ${lib.makeBinPath runtimeDeps} \
      --prefix PATH : $out/bin

    cat > $out/bin/eidos <<'SCRIPT'
    #!/bin/sh
    here=$(dirname "$(readlink -f "$0")")
    exec "$here/.eidos-qs" -n -p "''${EIDOS_SHELL_PATH:-$here/../share/eidos}" "$@"
    SCRIPT
    chmod +x $out/bin/eidos
  '';

  passthru = {
    shellPath = "${finalAttrs.finalPackage}/share/eidos";
    updateScript = nix-update-script { };
  };

  meta = {
    description = "Desktop shell for KDE Plasma 6 on Wayland, built with Quickshell";
    homepage = "https://github.com/Appaxaap/Eidos";
    changelog = "https://github.com/Appaxaap/Eidos/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
    mainProgram = "eidos";
  };
})
