{
  lib,
  buildGoModule,
  fetchFromGitHub,
  nix-update-script,
}:

buildGoModule (finalAttrs: {
  pname = "tie";
  version = "1.3.1";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "haris-rancevas";
    repo = "tie";
    tag = "v${finalAttrs.version}";
    hash = "sha256-jzBTXCjjbVnysTJVszERG3o8wqE5xNvFnAJOC+LGNA0=";
  };

  vendorHash = "sha256-o1g3+JbX/KyQaM8dg37g/xrY1oy0Q71Sqe1IxD9ia9U=";

  subPackages = [ "cmd/tie" ];

  # Icons and snippets are embedded, so a static binary is enough.
  env.CGO_ENABLED = 0;

  ldflags = [
    "-s"
    "-w"
    "-X main.version=v${finalAttrs.version}"
  ];

  doCheck = false;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Fast, mouse-friendly code editor for the terminal";
    homepage = "https://github.com/haris-rancevas/tie";
    changelog = "https://github.com/haris-rancevas/tie/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    mainProgram = "tie";
    platforms = lib.platforms.linux;
  };
})
