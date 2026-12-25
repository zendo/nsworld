{
  lib,
  buildGoModule,
  fetchFromGitHub,
  wrapGAppsHook3,
  atk,
  cairo,
  gdk-pixbuf,
  glib,
  gtk3,
  pango,
  webkitgtk_4_1,
  libsoup_3,
  libsecret,
  libappindicator-gtk3,
  libdbusmenu-gtk3,
  gtk-layer-shell,
  libx11,
  libxtst,
  libxscrnsaver,
  libepoxy,
  pkgs,
  nix-update-script,
}:
let
  # Not through the package set: this flake's overlay adds packages with
  # prev.callPackage, which cannot see the other packages in pkgs/.
  alma-server = pkgs.callPackage ../alma-server/package.nix { };


  # MyGo dlopens the whole toolkit by name, so these have to be on the library
  # path rather than linked.
  runtimeLibs = [
    glib
    gtk3
    atk
    cairo
    gdk-pixbuf
    pango
    webkitgtk_4_1
    libsoup_3
    libsecret
    libappindicator-gtk3
    libdbusmenu-gtk3
    gtk-layer-shell
    libx11
    libxtst
    libxscrnsaver
    libepoxy
  ];
in
buildGoModule (finalAttrs: {
  pname = "alma-desktop";
  version = "0.4.3043";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "yetone";
    repo = "alma";
    tag = "v${finalAttrs.version}";
    hash = "sha256-NNB1N2W1nvo+18aczHMOCeCUDgSAbxv/d+DQPkrT9jc=";
  };

  vendorHash = "sha256-+gpu6bQnlBYcmaTEgQWgNJTfqhRiKLT592W177LlhnE=";

  modRoot = "desktop-native";
  subPackages = [ "." ];
  env.CGO_ENABLED = "0";

  ldflags = [
    "-s"
    "-w"
    "-X=github.com/egoist/mygo.production=1"
    "-X=github.com/egoist/mygo.packageName=Alma"
    "-X=github.com/egoist/mygo.packageVersion=${finalAttrs.version}"
    "-X=github.com/egoist/mygo.packageIdentifier=com.yetone.alma.native"
  ];

  nativeBuildInputs = [ wrapGAppsHook3 ];

  buildInputs = runtimeLibs;

  # The main package is desktop-native, so the executable is named after it.
  postInstall = ''
    mv $out/bin/desktop-native $out/bin/alma
  '';

  preFixup = ''
    gappsWrapperArgs+=(
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs}
      --set-default ALMA_SERVER_CMD ${alma-server}/bin/alma-server
    )
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "AI agent harness and herdr GUI client";
    longDescription = ''
      Alma shows every Claude Code, Codex and pi agent as a chat and lets you
      answer from your desk or your phone. This package is the native desktop
      front end (desktop-native, Go + MyGo); it runs the alma-server backend
      from ALMA_SERVER_CMD, a checkout's bin/server.mjs, or an alma-server
      bundle beside the executable.
    '';
    homepage = "https://github.com/yetone/alma";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "alma";
  };
})
