{
  lib,
  buildGoModule,
  fetchFromGitHub,
  nix-update-script,
}:

buildGoModule (finalAttrs: {
  pname = "alma-server";
  version = "0.4.3043";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "yetone";
    repo = "alma";
    tag = "v${finalAttrs.version}";
    hash = "sha256-NNB1N2W1nvo+18aczHMOCeCUDgSAbxv/d+DQPkrT9jc=";
  };

  vendorHash = "sha256-uYJmcZTgItvmfY2xEg7z4ZZQCHZrfmiRMKvKaokEkrQ=";

  modRoot = "server-go";
  subPackages = [ "cmd/alma-server" ];
  env.CGO_ENABLED = "0";

  ldflags = [
    "-s"
    "-w"
    "-X=main.buildVersion=${finalAttrs.version}"
  ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Alma backend: the Go server in front of the Node alma-server";
    longDescription = ''
      Alma's backend for the desktop app. The Go port owns the port and serves
      the routes it has taken over; everything else it forwards to the Node
      alma-server bundle, which it runs as a child process.
    '';
    homepage = "https://github.com/yetone/alma";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "alma-server";
  };
})
