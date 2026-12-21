{
  lib,
  stdenv,
  fetchgit,
  meson,
  ninja,
  pkg-config,
  wayland-scanner,
  shaderc,
  boost,
  cairo,
  curl,
  expat,
  ffmpeg,
  fontconfig,
  freetype,
  harfbuzz,
  icu,
  inter,
  libdisplay-info,
  libdrm,
  libepoxy,
  libgbm,
  libGL,
  libinput,
  libjpeg_turbo,
  libpng,
  libwebp,
  libx11,
  libxcursor,
  libxkbcommon,
  libxml2,
  nv-codec-headers,
  pam,
  pipewire,
  poppler,
  qt6Packages,
  seatd,
  spirv-tools,
  systemd,
  udev,
  vulkan-headers,
  vulkan-loader,
  wayland,
  wayland-protocols,
  zlib,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "cuarzo";
  version = "0-unstable-2026-12-20";

  src = fetchgit {
    url = "https://github.com/CuarzoSoftware/Cuarzo.git";
    rev = "9906cf652b33dfcee07f584b901d10ad5e7d0229";
    fetchSubmodules = true;
    hash = "sha256-p3j1PQs+qjfytGUIj1gSd0lxh/cDRvNJx68Pwh2MDJs=";
  };

  nativeBuildInputs = [
    meson
    ninja
    pkg-config
    wayland-scanner
    shaderc # glslc, for Ream's Vulkan shaders
  ];

  buildInputs = [
    boost
    cairo
    curl
    expat
    ffmpeg
    fontconfig
    freetype
    harfbuzz
    icu
    inter
    libdisplay-info
    libdrm
    libepoxy
    libgbm
    libGL
    libinput
    libjpeg_turbo
    libpng
    libwebp
    libx11
    libxcursor
    libxkbcommon
    libxml2
    nv-codec-headers
    pam
    pipewire
    poppler
    qt6Packages.qtbase
    seatd
    spirv-tools
    systemd
    udev
    vulkan-headers
    vulkan-loader
    wayland
    wayland-protocols
    zlib
  ];

  mesonBuildType = "release";

  # Only the Qt platform theme plugin links Qt; the session script sets QT_PLUGIN_PATH.
  dontWrapQtApps = true;

  # Skia's translation units are large; keep memory use bounded on high-core builders.
  preBuild = ''
    export NIX_BUILD_CORES=$(( NIX_BUILD_CORES > 8 ? 8 : NIX_BUILD_CORES ))
  '';

  postPatch = ''
    # Upstream hardcodes /usr for the fonts and the portal files.
    substituteInPlace subprojects/cz-kay/meson.build \
      --replace-fail "FONTS_INSTALL_DIR = join_paths('/usr/share/fonts/cuarzo')" \
        "FONTS_INSTALL_DIR = join_paths(get_option('prefix'), get_option('datadir'), 'fonts', 'cuarzo')"

    substituteInPlace subprojects/cz-portal/meson_options.txt \
      subprojects/cz-desk/meson_options.txt \
      --replace-fail "/usr/share/xdg-desktop-portal" "share/xdg-desktop-portal"

    # qmake reports Nix's read-only Qt store path; install into the same plugin prefix Qt uses.
    substituteInPlace subprojects/cz-qtcuarzo/meson.build \
      --replace-fail "plugins_dir = run_command(qmake, '-query', 'QT_INSTALL_PLUGINS', check : true).stdout().strip()" \
        "plugins_dir = get_option('libdir') / 'qt-6' / 'plugins'"

    # In-tree consumers cannot see Kay's configure_file output (installed under CZ/AK) because
    # cz_kay_dep only exposes source directories.
    substituteInPlace subprojects/cz-kay/meson.build \
      --replace-fail "include_directories : ['src', 'src/CZ']," \
        "include_directories : [include_directories('src', 'src/CZ'), include_directories('.')],"

    substituteInPlace \
      subprojects/cz-levels-pro/src/UI/PluginWindows.cpp \
      subprojects/cz-audiobox/examples/gain/gain.cpp \
      subprojects/cz-audiobox/examples/common/Plugin.h \
      --replace-fail '#include <CZ/AK/CZKayVersion.h>' '#include <CZKayVersion.h>'
  '';

  postInstall = ''
    # Kay looks fonts up through fontconfig; put Inter next to its icon font so it is found
    # whenever the package's share/fonts is in fontconfig's path.
    mkdir -p $out/share/fonts/cuarzo
    ln -s ${inter}/share/fonts/* $out/share/fonts/cuarzo/

    # The Qt platform theme plugin lives in cuarzo's output, not in Qt's own plugin path.
    substituteInPlace $out/bin/cuarzo-session \
      --replace-fail 'export QT_QPA_PLATFORMTHEME=cuarzo' \
        'export QT_QPA_PLATFORMTHEME=cuarzo
export QT_PLUGIN_PATH="''${QT_PLUGIN_PATH:+$QT_PLUGIN_PATH:}${placeholder "out"}/lib/qt-6/plugins"'
  '';

  passthru.providedSessions = [ "cuarzo" ];

  meta = {
    description = "The Cuarzo Framework: Wayland compositor, GUI toolkit, desktop shell and apps";
    homepage = "https://github.com/CuarzoSoftware/Cuarzo";
    changelog = "https://github.com/CuarzoSoftware/Cuarzo/commits/${finalAttrs.src.rev}";
    license = with lib.licenses; [
      lgpl21Only
      gpl3Only
      gpl3Plus
      mit
      asl20
      bsd3
      ofl
    ];
    mainProgram = "cuarzo-session";
    platforms = lib.platforms.linux;
  };
})
