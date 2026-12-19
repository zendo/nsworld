{
  lib,
  addDriverRunpath,
  buildGoModule,
  fetchFromGitHub,
  makeWrapper,
  copyDesktopItems,
  makeDesktopItem,
  cairo,
  fontconfig,
  glib,
  libkrb5,
  libxcb,
  pango,
  vulkan-loader,
  xcb-util-cursor,
  nix-update-script,
}:

let
  runtimeLibs = [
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
  version = "0.4.93";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "t8y2";
    repo = "motty";
    tag = "v${finalAttrs.version}";
    hash = "sha256-NjigFTD4e1Mvz/tGQrENBuykpTVQSduguvKGAOUi5/A=";
  };

  vendorHash = "sha256-iLb16EIC1viJx54ixxIBn2yF0MzYHJshcNmHCASh/NI=";

  subPackages = [ "cmd/motty" ];

  # Viva reaches the system through purego, never cgo, as the release build does.
  env.CGO_ENABLED = 0;

  nativeBuildInputs = [
    makeWrapper
    copyDesktopItems
  ];

  postPatch = ''
    # go.mod expects vivaui/viva beside the checkout; point it at the commit
    # release v0.4.93 was built against.
    substituteInPlace go.mod \
      --replace-fail 'github.com/vivaui/viva v0.0.0' 'github.com/vivaui/viva v0.7.2-0.20261219014726-e46c6ecf8dc7' \
      --replace-fail 'replace github.com/vivaui/viva => ../viva' ""
    cat >> go.sum <<'EOF'
    github.com/vivaui/viva v0.7.2-0.20261219014726-e46c6ecf8dc7 h1:BTIeCzoj6cQPAc/TOSJMjOflMBnhC1Exmd5gzaYUoak=
    github.com/vivaui/viva v0.7.2-0.20261219014726-e46c6ecf8dc7/go.mod h1:e9In6+J77G7B9ow4enZ2FSOFh7U3q4cQ5iJr3Qn/Olk=
    EOF
  '';

  # The tests need network, displays and hardware; the release build does not run them.
  doCheck = false;

  # Kept outside bin/ so the executable keeps its name for WM_CLASS and the
  # desktop entry, which a wrapper named .motty-wrapped would change.
  desktopItems = [
    (makeDesktopItem {
      name = "dev.motty.app";
      desktopName = "Motty";
      comment = "SSH client with terminal, SFTP, port forwarding and an AI assistant";
      exec = "motty %U";
      icon = "motty";
      terminal = false;
      categories = [ "System" ];
      keywords = [ "ssh" "terminal" "sftp" "remote" ];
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

  postInstall = ''
    mkdir -p $out/libexec/motty
    mv $out/bin/motty $out/libexec/motty/motty

    # 1024x1024 is not part of the hicolor spec, so icon themes never look there.
    install -Dm644 assets/icon.svg $out/share/icons/hicolor/scalable/apps/motty.svg
  '';

  postFixup = ''
    makeWrapper $out/libexec/motty/motty $out/bin/motty \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs} \
      --suffix VK_ADD_DRIVER_FILES : "${addDriverRunpath.driverLink}/share/vulkan/icd.d"
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Desktop SSH client with terminal, SFTP, port forwarding and an AI assistant";
    homepage = "https://github.com/t8y2/motty";
    changelog = "https://github.com/t8y2/motty/blob/${finalAttrs.src.tag}/docs/releases/${finalAttrs.version}.md";
    license = lib.licenses.mit;
    mainProgram = "motty";
    platforms = lib.platforms.linux;
  };
})
