{
  lib,
  buildGo127Module,
  fetchFromGitHub,
  wrapGAppsHook3,
  copyDesktopItems,
  makeDesktopItem,
  gtk3,
  glib,
  libsecret,
  libpulseaudio,
  alsa-lib,
  libayatana-appindicator,
  gtk-layer-shell,
  nix-update-script,
}:

buildGo127Module (finalAttrs: {
  pname = "milkfrog-music";
  version = "0.3.5";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "MilkFrogDevGroup";
    repo = "milkfrog-music";
    tag = "v${finalAttrs.version}";
    hash = "sha256-EBSzWZsfyhMvCbKfPPQUCv8pmRcZ3m5B1M6ppnarfAA=";
  };

  vendorHash = "sha256-lpsUg5BTbKd/QjSMZwjdJ3asngQGV6akgHTgnCqPnMM=";

  nativeBuildInputs = [
    wrapGAppsHook3
    copyDesktopItems
  ];

  env.CGO_ENABLED = "0";

  # Only the app itself; icon/ and scripts/ are separate main packages.
  subPackages = [ "." ];
  tags = [ "mygo_noinspector" ];

  # What `mygo build` links into a release, minus its update feed flags: Nix
  # owns the installation, so the built-in updater stays disabled.
  #   production=1     makes mygo.IsDev() false: developer tools off
  #   packageVersion   App.Version, the version the UI and the updater show
  #   packageIdentifier  names the keyring entry of the login session and the
  #                    single-instance socket
  #   packageName      App.Name; without it the title falls back to the
  #                    executable name, which here is .milkfrog-music-wrapped
  # buildGoModule joins this list with spaces before handing it to the linker,
  # so the name with its space has to be quoted.
  ldflags = [
    "-s"
    "-w"
    "-X=github.com/egoist/mygo.production=1"
    "-X=github.com/egoist/mygo.packageVersion=${finalAttrs.version}"
    "-X=github.com/egoist/mygo.packageIdentifier=bond.naiwagroup.music"
    (lib.escapeShellArg "-X=github.com/egoist/mygo.packageName=MilkFrog Music")
  ];

  #   libsecret  libsecret-1.so.0 keeps the NetEase login session
  #   libpulseaudio / alsa-lib  libpulse-simple.so.0, with libasound.so.2 as
  #              the fallback when no PulseAudio or PipeWire server is running
  #   gtk-layer-shell  libgtk-layer-shell.so.0 for the floating lyrics window
  preFixup = ''
    gappsWrapperArgs+=(
      --prefix LD_LIBRARY_PATH : "${
        lib.makeLibraryPath [
          gtk3
          glib
          libsecret
          libpulseaudio
          alsa-lib
          libayatana-appindicator
          gtk-layer-shell
        ]
      }"
    )
  '';

  # The MyGo patches add the first-mix and touch APIs the app compiles against,
  # so they are not optional. buildGoModule also runs preBuild in the fixed-output
  # modules derivation, where vendor/ does not exist yet; it only has to record
  # the pristine module set, so it is blanked out there.
  preBuild = ''
    chmod -R u+w vendor/github.com/egoist/mygo
    for fix in patches/*.patch; do
      patch --batch --fuzz=0 -d vendor/github.com/egoist/mygo -p1 < "$fix"
    done
  '';

  overrideModAttrs = _final: _previous: {
    preBuild = "";
  };

  desktopItems = [
    (makeDesktopItem {
      name = "milkfrog-music";
      desktopName = "MilkFrog Music";
      comment = "第三方网易云音乐桌面客户端";
      exec = "milkfrog-music";
      icon = "milkfrog-music";
      categories = [
        "AudioVideo"
        "Audio"
        "Player"
      ];
      terminal = false;
    })
  ];

  postInstall = ''
    install -Dm644 resources/milkfrog.png \
      $out/share/icons/hicolor/1024x1024/apps/milkfrog-music.png

    install -Dm644 LICENSE resources/{Desktop-Audio-Notices.md,go-aac-*.txt,go-m4a-MIT.txt,go-mp3-MIT.txt,simd-MIT.txt} \
      -t $out/share/licenses/milkfrog-music
  '';

  # The suite needs a display and live network.
  doCheck = false;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Third-party NetEase Cloud Music desktop client built with MyGo";
    homepage = "https://music.naiwagroup.bond";
    downloadPage = "https://github.com/MilkFrogDevGroup/milkfrog-music";
    changelog = "https://github.com/MilkFrogDevGroup/milkfrog-music/blob/${finalAttrs.src.tag}/CHANGELOG.md";
    license = lib.licenses.agpl3Only;
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    mainProgram = "milkfrog-music";
    maintainers = with lib.maintainers; [ zendo ];
  };
})
