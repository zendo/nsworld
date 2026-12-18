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
  version = "0.4.90";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "t8y2";
    repo = "motty";
    tag = "v${finalAttrs.version}";
    hash = "sha256-0lF37+VYj0BdlQmqMTxk/H5YrGdEKR8jn1SMcV811n8=";
  };

  vendorHash = "sha256-wMbOoHxwO2v2Efkp7JfwXxCYFn7RnmoRlQaanTTH1LQ=";

  subPackages = [ "cmd/motty" ];

  # Viva reaches the system through purego, never cgo, as the release build does.
  env.CGO_ENABLED = 0;

  nativeBuildInputs = [
    makeWrapper
    copyDesktopItems
  ];

  postPatch = ''
    # go.mod expects vivaui/viva beside the checkout; point it at the commit
    # release v0.4.89 was built against.
    substituteInPlace go.mod \
      --replace-fail 'github.com/vivaui/viva v0.0.0' 'github.com/vivaui/viva v0.7.2-0.20261217155207-2b4919896fff' \
      --replace-fail 'replace github.com/vivaui/viva => ../viva' ""
    cat >> go.sum <<'EOF'
    github.com/vivaui/viva v0.7.2-0.20261217155207-2b4919896fff h1:dG7OpAtM72JALddcnaX3B+gyROwBulx8AwRLpo6E3Ro=
    github.com/vivaui/viva v0.7.2-0.20261217155207-2b4919896fff/go.mod h1:e9In6+J77G7B9ow4enZ2FSOFh7U3q4cQ5iJr3Qn/Olk=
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

    install -Dm644 assets/icon.png $out/share/icons/hicolor/1024x1024/apps/motty.png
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
