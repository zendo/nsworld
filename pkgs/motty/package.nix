{
  lib,
  addDriverRunpath,
  buildGoModule,
  fetchFromGitHub,
  makeWrapper,
  copyDesktopItems,
  makeDesktopItem,
  alsa-lib,
  cairo,
  fontconfig,
  glib,
  libkrb5,
  libxcb,
  pango,
  vulkan-loader,
  xcb-util-cursor,
  xdg-utils,
  zenity,
  nix-update-script,
}:

let
  # Upstream replaces github.com/vivaui/viva with ../viva, so the commit is
  # not recorded in motty's go.mod. Pin it here next to the motty version.
  vivaSrc = fetchFromGitHub {
    owner = "vivaui";
    repo = "viva";
    rev = "bdfae3fc3f449a66b7ea52e862c9fd520fec75f7";
    hash = "sha256-IjOPIjQHmMDJFNrJwXw42l6s4+U5ecH9iW+XDWIFt3k=";
  };

  runtimeLibs = [
    alsa-lib
    cairo
    fontconfig
    glib
    libkrb5
    libxcb
    pango
    vulkan-loader
    xcb-util-cursor
  ];
in
buildGoModule (finalAttrs: {
  pname = "motty";
  version = "0.5.14";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "t8y2";
    repo = "motty";
    tag = "v${finalAttrs.version}";
    hash = "sha256-9h05b9eNdZnMWecRU5tOM+7Uu4/8NQrZ+7YOENSEWpg=";
  };

  vendorHash = "sha256-JCLn+uBvTxyZBNbYzzdwh86zsKrIhgvPloyuewpXTp8=";

  subPackages = [ "cmd/motty" ];

  # Upstream Linux builds disable cgo and load system libraries via purego.
  env.CGO_ENABLED = 0;

  nativeBuildInputs = [
    makeWrapper
    copyDesktopItems
  ];

  postPatch = ''
    cp -r --no-preserve=mode ${vivaSrc} ../viva
  '';

  # The tests need network, displays and hardware; the release build does not run them.
  doCheck = false;

  postInstall = ''
    mkdir -p $out/libexec/motty
    mv $out/bin/motty $out/libexec/motty/motty

    # 1024x1024 is not part of the hicolor spec, so icon themes never look there.
    install -Dm644 assets/icon.svg $out/share/icons/hicolor/scalable/apps/motty.svg
  '';

  postFixup = ''
    makeWrapper $out/libexec/motty/motty $out/bin/motty \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs} \
      --suffix PATH : ${
        lib.makeBinPath [
          xdg-utils
          zenity
        ]
      } \
      --suffix VK_ADD_DRIVER_FILES : "${addDriverRunpath.driverLink}/share/vulkan/icd.d"
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "dev.motty.app";
      desktopName = "Motty";
      comment = finalAttrs.meta.description;
      exec = "motty %U";
      icon = "motty";
      terminal = false;
      categories = [ "System" ];
      keywords = [
        "ssh"
        "terminal"
        "sftp"
        "remote"
      ];
      startupWMClass = "motty";
      mimeTypes = [
        "text/markdown"
        "x-scheme-handler/ssh"
        "x-scheme-handler/telnet"
        "x-scheme-handler/sftp"
        "x-scheme-handler/xshell"
        "x-scheme-handler/xftp"
        "x-scheme-handler/jms"
      ];
    })
  ];

  passthru = {
    inherit vivaSrc;
    updateScript = nix-update-script { };
  };

  meta = {
    description = "Desktop SSH client with terminal, SFTP, port forwarding and an AI assistant";
    homepage = "https://motty.page";
    downloadPage = "https://github.com/t8y2/motty/releases";
    changelog = "https://github.com/t8y2/motty/blob/${finalAttrs.src.tag}/docs/releases/${finalAttrs.version}.md";
    license = lib.licenses.asl20;
    mainProgram = "motty";
    platforms = lib.platforms.linux;
  };
})
