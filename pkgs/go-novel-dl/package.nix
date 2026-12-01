{
  lib,
  buildGoModule,
  fetchFromGitHub,
  nix-update-script,
}:

buildGoModule (finalAttrs: {
  pname = "go-novel-dl";
  version = "1.0.23";

  src = fetchFromGitHub {
    owner = "guohuiyuan";
    repo = "go-novel-dl";
    tag = "v${finalAttrs.version}";
    hash = "sha256-n4ib6bqbPluSBPIpZRIWwpFKkHicOI4SbTA1+1rN2u8=";
  };

  subPackages = [ "cmd/novel-dl" ];

  vendorHash = "sha256-Kq7KOLpx1b2zPT9XuZ9wv2PiLZ79p5m9QjjUEy5tHMM=";

  ldflags = [ "-s" ];

  doCheck = false;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Multi-site Chinese web novel downloader with CLI and embedded Web UI";
    homepage = "https://github.com/guohuiyuan/go-novel-dl";
    license = lib.licenses.agpl3Only;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "novel-dl";
  };

})
