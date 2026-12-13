{
  lib,
  fetchFromGitHub,
  flutter350,
  mpv-unwrapped,
  libsecret,
  libpulseaudio,
  webkitgtk_4_1,
  nix-update-script,
}:

flutter350.buildFlutterApplication (finalAttrs: {
  pname = "yesplaymusic";
  version = "3.1.1";

  src = fetchFromGitHub {
    owner = "qier222";
    repo = "YesPlayMusic";
    tag = "v${finalAttrs.version}";
    hash = "sha256-pw3uzTOMFesOhsTKb2zDOvyct/3hJG88jbJm+EWK2WE=";
  };

  # Generated from the repo's pubspec.lock with `yq -o=json pubspec.lock`.
  pubspecLock = lib.importJSON ./pubspec.lock.json;

  # Upstream pins a media_kit dependency to a Git commit for Windows ARM64
  # support; pub still resolves that source on Linux.
  gitHashes = {
    media_kit_libs_windows_audio = "sha256-9gN/sXAapvydOWYJhQ8RpN36NOw4q54UenwsxKsa3ds=";
  };

  # Playback goes through media_kit, which dlopen()s libmpv; libsecret and
  # libpulseaudio back the app's optional integrations. The web sign-in helper
  # links WebKitGTK even when the feature is unused at runtime.
  buildInputs = [
    mpv-unwrapped
    libsecret
    libpulseaudio
    webkitgtk_4_1
  ];

  postInstall = ''
    install -Dm644 linux/packaging/yesplaymusic.desktop \
      $out/share/applications/yesplaymusic.desktop
    install -Dm644 linux/packaging/yesplaymusic.png \
      $out/share/icons/hicolor/512x512/apps/yesplaymusic.png
  '';

  # The flutter hook installs the bundle under $out/app/$pname, which
  # stripDebugList does not cover.
  stripAllList = [ "app" ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Desktop music player with a plugin system";
    homepage = "https://github.com/qier222/YesPlayMusic";
    license = lib.licenses.gpl3Only;
    maintainers = with lib.maintainers; [ ];
    mainProgram = "yesplaymusic";
    platforms = lib.platforms.linux;
  };
})
