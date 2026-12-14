{
  lib,
  buildGo127Module,
  fetchFromGitHub,
  wrapGAppsHook4,
  copyDesktopItems,
  makeDesktopItem,
  makeWrapper,
  gtk4,
  gtk4-layer-shell,
  glib,
  glib-networking,
  gst_all_1,
  libsecret,
  libpulseaudio,
  alsa-lib,
  libayatana-appindicator,
  webkitgtk_6_0,
  libsoup_3,
  nix-update-script,
}:

buildGo127Module (finalAttrs: {
  pname = "mygo-music";
  version = "0.1.27";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "egoist";
    repo = "mygo-music";
    tag = "v${finalAttrs.version}";
    hash = "sha256-Lq1DJPyPB53yysg06Kh6ISQQk8rbS9VhWrOKIITaJ8w=";
  };

  vendorHash = "sha256-hok43kzWevHpztEFCvWChfymeIhaQ1Jbvlj+ZaJ858A=";

  nativeBuildInputs = [
    wrapGAppsHook4
    copyDesktopItems
  ];

  # webkit, not only dlopened by name: the GIO TLS module has to be in the
  # wrapper's GIO_EXTRA_MODULES, which the hook takes from buildInputs.
  # The GStreamer packages, likewise, have to be in buildInputs for their setup
  # hook to put the plugins in GST_PLUGIN_SYSTEM_PATH_1_0, which the apps
  # wrapper then sets: the AAC decoder is found by element name, not linked.
  #   gst-plugins-base  libgstapp, audioconvert, the app plugin appsrc/appsink
  #   gst-libav         avdec_aac, the one decoder the app needs (it falls back
  #                     to gst-plugins-bad's faad only without libav); upstream's
  #                     test workflow installs exactly these two
  buildInputs = [
    glib-networking
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
    gst_all_1.gst-libav
  ];

  env.CGO_ENABLED = "0";

  # wrapGAppsHook3 renames what it wraps to .mygo-music-wrapped, and the app then
  # names its Wayland app id, WM_CLASS and StartupWMClass after that executable:
  # "GTK names the class of the windows and the app id after the program"
  # (mygo internal/linux/app.go). The id no longer matched mygo-music.desktop, so
  # the taskbar had no icon while the tray did. Keep the binary's own name in
  # libexec and build the wrapper below from gappsWrapperArgs instead.
  dontWrapGApps = true;

  subPackages = [ "." ];
  tags = [
    "mygo_noinspector"
    "mygo_nodownload"
  ];

  # What `mygo build` gets from mygo.config.ts and injects itself. The config
  # is TypeScript, which only `go tool mygo build` can read (through bun or
  # node), so the values are repeated here and node is not needed to build.
  #   production=1     mygo.IsDev() false: developer tools off
  #   packageVersion   App.Version, what the about panel shows
  #   packageIdentifier  names the single-instance socket and the user data dir
  #   packageName      App.Name; else the title falls back to the executable
  #                    name, which the wrapper renames to .mygo-music-wrapped
  #   packageURLSchemes  the mygo-music:// deep links the app registers
  # buildGoModule joins this list with spaces, so the name has to be quoted.
  ldflags = [
    "-s"
    "-w"
    "-X=github.com/egoist/mygo.production=1"
    "-X=github.com/egoist/mygo.packageVersion=${finalAttrs.version}"
    "-X=github.com/egoist/mygo.packageIdentifier=dev.egoist.music"
    "-X=github.com/egoist/mygo.packageURLSchemes=mygo-music"
    (lib.escapeShellArg "-X=github.com/egoist/mygo.packageName=MyGo Music")
  ];

  # AAC in MP4 is decoded through GStreamer (mygo internal/audio/aac on
  # linux/amd64 and arm64) by purego, so the test binary has to find
  # libgstreamer and libgstapp where the loader looks: the plugins come from
  # buildInputs through GST_PLUGIN_SYSTEM_PATH_1_0, the libraries not at all.
  # Without them internal/local skips the AAC tracks and internal/player fails.
  checkPhase = ''
    runHook preCheck
    export LD_LIBRARY_PATH="${
      lib.makeLibraryPath [
        gst_all_1.gstreamer
        gst_all_1.gst-plugins-base
      ]
    }"''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}
    go test ./...
    runHook postCheck
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "mygo-music";
      desktopName = "MyGo Music";
      comment = "A music player for your files and more";
      # %U hands the app the mygo-music:// links it registers.
      exec = "mygo-music %U";
      icon = "mygo-music";
      categories = [
        "AudioVideo"
        "Audio"
        "Player"
      ];
      mimeTypes = [ "x-scheme-handler/mygo-music" ];
      terminal = false;
      extraConfig = {
        StartupWMClass = "mygo-music";
      };
    })
  ];

  postInstall = ''
    mkdir -p $out/libexec
    mv $out/bin/mygo-music $out/libexec/mygo-music

    install -Dm644 resources/icon.png \
      $out/share/icons/hicolor/1024x1024/apps/mygo-music.png

    install -Dm644 LICENSE $out/share/licenses/mygo-music/LICENSE
  '';

  # MyGo dlopens these with purego instead of linking them, so an RPATH is not
  # enough and they have to be on LD_LIBRARY_PATH. gdk-pixbuf, pango, cairo and
  # libX11 come in as DT_NEEDED of gtk4, so naming them again would resolve
  # nothing new. gappsWrapperArgs (GSettings schemas, gdk-pixbuf loaders, GIO
  # modules for TLS) is filled by the hook and appended here.
  #   gtk4       libgtk-4.so.1 (GDK is part of it), 4.14 or later; 0.1.27 moved
  #              there from libgtk-3.so.0 with MyGo v1.0.0-beta.12, which the
  #              changelog only calls an update
  #   gtk4-layer-shell  libgtk4-layer-shell.so.0, loaded on Wayland before GTK
  #              because it stands in for libwayland-client's functions there;
  #              optional, and panels are plain windows without it
  #   glib       libglib-2.0.so.0, the first library loaded at startup
  #   libsecret  keeps the session of a plugin that signs in
  #   libpulseaudio / alsa-lib  playback, alsa as the fallback without pulse
  #   libayatana-appindicator3.so.1  tray icon
  #   webkitgtk_6_0 (libwebkitgtk-6.0.so.4, libjavascriptcoregtk-6.0.so.1),
  #     libsoup_3  the plugin sign-in pages (host.webSignIn)
  #   gstreamer (libgstreamer-1.0.so.0), gst-plugins-base (libgstapp-1.0.so.0)
  #     decode AAC in MP4 since 0.1.27; without a decoder the track is skipped
  #     when scanning and fails to play
  postFixup = ''
    makeWrapper $out/libexec/mygo-music $out/bin/mygo-music \
      --prefix LD_LIBRARY_PATH : "${
        lib.makeLibraryPath [
          gtk4
          gtk4-layer-shell
          glib
          libsecret
          libpulseaudio
          alsa-lib
          libayatana-appindicator
          webkitgtk_6_0
          libsoup_3
          gst_all_1.gstreamer
          gst_all_1.gst-plugins-base
        ]
      }" \
      "''${gappsWrapperArgs[@]}"
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Native music player you extend with plugins";
    homepage = "https://github.com/egoist/mygo-music";
    changelog = "https://github.com/egoist/mygo-music/blob/${finalAttrs.src.tag}/CHANGELOG.md";
    license = lib.licenses.agpl3Only;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "mygo-music";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
})
