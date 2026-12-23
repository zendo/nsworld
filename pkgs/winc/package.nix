{
  lib,
  stdenv,
  fetchFromGitHub,
  rustPlatform,
  pkg-config,
  makeWrapper,
  fontconfig,
  libX11,
  libXcursor,
  libXi,
  libxcb,
  libxkbcommon,
  wayland,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "winc";
  version = "0.3.1030";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "DEEIX-AI";
    repo = "Winc";
    tag = "v${finalAttrs.version}";
    hash = "sha256-o79kwvV1AQsC6d3EvWu2+h1Jjhi8KT5YXFRiXqZlLOk=";
  };

  cargoHash = "sha256-ih4XxP1MWDukAUbzbE5Dgxx9OZpGiPt0p4UN7pUA7go=";

  # The editor and the terminal helper it launches beside itself. The server is
  # built for this host only: it is uploaded to a remote host and needs a
  # compatible glibc, in practice another NixOS machine.
  cargoBuildFlags = [
    "-p"
    "winc"
    "-p"
    "winc-pty"
    "-p"
    "winc-server"
  ];

  nativeBuildInputs = [
    pkg-config
    makeWrapper
  ];

  # Upstream's tests drive a real window, a pseudo-terminal and external tools.
  doCheck = false;

  postInstall = ''
    # winc looks for remote servers in ../lib/winc relative to itself, named
    # after the remote host's `uname -s` and `uname -m`.
    install -Dm755 $out/bin/winc-server \
      $out/lib/winc/winc-server-Linux-${stdenv.hostPlatform.parsed.cpu.name}
    rm $out/bin/winc-server

    install -Dm644 release/linux/winc.desktop $out/share/applications/winc.desktop
    install -Dm644 release/linux/winc-url-handler.desktop \
      $out/share/applications/winc-url-handler.desktop
    install -Dm644 release/linux/winc.xml $out/share/mime/packages/winc.xml
    install -Dm644 crates/winc-app/assets/icon.svg \
      $out/share/icons/hicolor/scalable/apps/winc.svg
    install -Dm644 crates/winc-app/assets/file-icons/project.svg \
      $out/share/icons/hicolor/scalable/mimetypes/application-x-winc-project.svg
    install -Dm644 release/linux/file-manager/winc-open-file.desktop \
      release/linux/file-manager/winc-open-folder.desktop -t $out/share/kio/servicemenus
    install -Dm644 release/linux/file-manager/*.nemo_action -t $out/share/nemo/actions
    install -Dm644 LICENSE NOTICE -t $out/share/licenses/${finalAttrs.pname}
  '';

  # Winit and CPUI load their X11, Wayland, xkbcommon and fontconfig libraries
  # at run time, so they are not in the ELF and need a search path.
  postFixup = ''
    wrapProgram $out/bin/winc \
      --prefix LD_LIBRARY_PATH : ${
        lib.makeLibraryPath [
          fontconfig
          libX11
          libXcursor
          libXi
          libxcb
          libxkbcommon
          wayland
        ]
      }
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Fast, lightweight desktop code editor with its own rendering engine";
    homepage = "https://winc.si";
    downloadPage = "https://github.com/DEEIX-AI/Winc/releases";
    changelog = "https://github.com/DEEIX-AI/Winc/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.gpl3Plus;
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "winc";
  };
})
