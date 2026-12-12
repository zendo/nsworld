{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  ninja,
  pkg-config,
  wrapGAppsHook4,
  alsa-lib,
  cairo,
  curl,
  ffmpeg,
  fontconfig,
  gdk-pixbuf,
  glib,
  glib-networking,
  gtk4,
  harfbuzz,
  icu,
  libjpeg_turbo,
  libpng,
  libpulseaudio,
  libsecret,
  libsoup_3,
  librsvg,
  libwebp,
  openssl,
  pango,
  webkitgtk_6_0,
  nix-update-script,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "shadetube";
  version = "0.18.0";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "shadesofdeath";
    repo = "ShadeTube";
    tag = "v${finalAttrs.version}";
    hash = "sha256-JZO38KQ6VEIFNM+v8CxHOrLKgtT0OsXisWfyjcvp4Cs=";
  };

  nativeBuildInputs = [
    cmake
    ninja
    pkg-config
    wrapGAppsHook4
  ];

  # Every library the Linux modules look up with pkg_check_modules or find_package: GTK4 / WebKitGTK / libsoup for the
  # window and the YouTube Music sign-in, FFmpeg for audio and video decoding, PulseAudio for song recognition, cairo /
  # Pango / HarfBuzz / librsvg / the image decoders for drawing, ICU for sorted library listings.
  buildInputs = [
    alsa-lib
    cairo
    curl
    ffmpeg
    fontconfig
    gdk-pixbuf
    glib
    # TLS for libsoup (the WebKitGTK sign-in window): wrapGAppsHook4 adds its GIO module from buildInputs itself.
    glib-networking
    gtk4
    harfbuzz
    icu
    libjpeg_turbo
    libpng
    libpulseaudio
    libsecret
    libsoup_3
    librsvg
    libwebp
    openssl
    pango
    webkitgtk_6_0
  ];

  # The test programs (developer tools, ON by default) are not built or installed.
  cmakeFlags = [ (lib.cmakeBool "ST_BUILD_TESTS" false) ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Native YouTube Music client with a local library, written in C++";
    homepage = "https://github.com/shadesofdeath/ShadeTube";
    changelog = "https://github.com/shadesofdeath/ShadeTube/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = with lib.licenses; [
      bsdOriginal
      ofl
    ];
    platforms = lib.platforms.linux;
    mainProgram = "shadetube";
  };
})
