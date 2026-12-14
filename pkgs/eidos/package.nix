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
  bash,
  sound-theme-freedesktop,
}:

let
  # scripts/*.py read KDE state through GObject introspection.
  python = python3.withPackages (ps: [ ps.pygobject3 ]);

  # scripts/read-text.sh reads every installed language, so this is what the
  # package ships: eng, the one Arch's tesseract always has. tesseract without
  # any language would drag in the whole traineddata set.
  tesseract-eng = tesseract.override { enableLanguages = [ "eng" ]; };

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
    tesseract-eng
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
  version = "1.4.0";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "Appaxaap";
    repo = "Eidos";
    tag = "v${finalAttrs.version}";
    hash = "sha256-4EgUmak943XHce6l+z8MdX1OelFRW5+4ZJOxZTX7AGk=";
  };

  nativeBuildInputs = [ makeWrapper ];

  # Eidos is written for Arch, so the few things it reads from the system by
  # absolute path point into /usr. Redirect them to the store; without this the
  # emoji picker, the shutter sound, the calculator and the lock screen
  # installer silently stop working.
  postPatch = ''
    substituteInPlace scripts/emoji.py \
      --replace-fail '"/usr/share/plasma/emoji/en.dict"' \
      '"${kdePackages.plasma-desktop}/share/plasma/emoji/en.dict"'

    # Both the notification list and the notch's sound picker play it.
    substituteInPlace services/Notifications.qml modules/notch/SettingsNotchView.qml \
      --replace-fail '"/usr/share/sounds/freedesktop/stereo/camera-shutter.oga"' \
      '"${sound-theme-freedesktop}/share/sounds/freedesktop/stereo/camera-shutter.oga"'

    # qalc runs under a landlock rule that names the binary it may execute.
    substituteInPlace modules/launcher/CalculatorService.qml \
      --replace-fail '/usr/bin/qalc' '${lib.getExe libqalculate}'

    substituteInPlace scripts/install-lockscreen.sh \
      --replace-fail '/usr/share/plasma/shells/org.kde.plasma.desktop' \
      '${kdePackages.plasma-desktop}/share/plasma/shells/org.kde.plasma.desktop'

    # scripts/eidos.sh drives a running shell over IPC. It finds qs on PATH in
    # the service, but KDE runs the script from the shortcuts, where quickshell
    # is not installed, so name the binary instead.
    substituteInPlace scripts/eidos.sh \
      --replace-fail 'qs -p' '${quickshell}/bin/qs -p'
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

  # -n: one Eidos at a time, like the upstream systemd unit.
  postFixup = ''
    makeWrapper ${quickshell}/bin/qs $out/bin/eidos \
      --add-flags "-n -p $out/share/eidos" \
      --prefix PATH : ${lib.makeBinPath runtimeDeps} \
      --prefix PATH : "$out/bin"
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
