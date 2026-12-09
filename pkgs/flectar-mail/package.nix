{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  dbus,
  fontconfig,
  freetype,
  gnupg,
  libGL,
  libx11,
  libxcursor,
  libxi,
  libxkbcommon,
  vulkan-loader,
  wayland,
  xdg-utils,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "flectar-mail";
  version = "0.1.0-beta.1";

  __structuredAttrs = true;

  # Release builds are only published for Linux; their PDFium is already
  # bundled in the package's private lib directory.
  src = fetchurl {
    url = "https://github.com/flectar/mail/releases/download/v${finalAttrs.version}/flectar-mail_0.1.0.beta.1_${
      if stdenv.hostPlatform.isAarch64 then "arm64" else "amd64"
    }.deb";
    hash =
      {
        x86_64-linux = "sha256-bM06K1HNJcbT+dudqfD89m69hfMuSmRb+0vDypXr5oU=";
        aarch64-linux = "sha256-5DsMKDQmMxrU0ADuhRLH6oorOGrPPStXIZ9vzLhDK4Y=";
      }
      .${stdenv.hostPlatform.system};
  };

  nativeBuildInputs = [
    autoPatchelfHook
    dpkg
    makeWrapper
  ];

  buildInputs = [
    dbus
    fontconfig
    freetype
    stdenv.cc.cc.lib
  ];

  # Slint, winit and the renderers load these at run time rather than link them.
  runtimeDependencies = [
    (lib.getLib fontconfig)
    libGL
    libx11
    libxcursor
    libxi
    libxkbcommon
    vulkan-loader
    wayland
  ];

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb --fsys-tarfile $src | tar -x -C .
    runHook postUnpack
  '';

  dontBuild = true;
  dontConfigure = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -a usr/. $out/
    runHook postInstall
  '';

  postFixup = ''
    # The PDF worker looks for its library relative to the executable, and
    # sign-in and mailto: links use the session's helper tools.
    wrapProgram $out/bin/flectar-mail \
      --set-default MALLOC_ARENA_MAX 1 \
      --set-default MALLOC_TRIM_THRESHOLD_ 65536 \
      --prefix PATH : ${
        lib.makeBinPath [
          gnupg
          xdg-utils
        ]
      }
  '';

  dontStrip = true;

  meta = {
    description = "Native email client with IMAP, SMTP, and JMAP support";
    homepage = "https://github.com/flectar/mail";
    changelog = "https://github.com/flectar/mail/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.agpl3Only;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "flectar-mail";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
})
