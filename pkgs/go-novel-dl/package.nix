{
  lib,
  buildGoModule,
  fetchFromGitHub,
  nix-update-script,
}:

buildGoModule (finalAttrs: {
  pname = "go-novel-dl";
  version = "1.1.0";

  src = fetchFromGitHub {
    owner = "guohuiyuan";
    repo = "go-novel-dl";
    tag = "v${finalAttrs.version}";
    hash = "sha256-1G/JNW6I/1zyG+HftxAUHFqqOp6Bb/v+VVXGAcMTrJI=";
  };

  subPackages = [ "cmd/novel-dl" ];

  vendorHash = "sha256-dGJG+jMk84O/6xwHuHe8JQ6ODB3t6OjpGfZZSRE9rT4=";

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
