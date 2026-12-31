{
  lib,
  buildGoModule,
  fetchFromGitHub,
  installShellFiles,
  nix-update-script,
}:

buildGoModule (finalAttrs: {
  pname = "fsend";
  version = "1.25.0";

  src = fetchFromGitHub {
    owner = "polius";
    repo = "fsend";
    tag = "v${finalAttrs.version}";
    hash = "sha256-yZ10FdX7nNcAxZ/pE8mzgdKF5RKlEwbvk5aqDrw/xxI=";
  };

  vendorHash = "sha256-Hm77H43Y+SGbusuLROo1z35alPBcXx3Ef+pjASVulNA=";

  subPackages = [ "cmd/fsend" ];

  # Upstream ships static binaries for every target.
  env.CGO_ENABLED = 0;

  ldflags = [
    "-s"
    "-w"
    "-X github.com/polius/fsend/internal/version.Version=${finalAttrs.version}"
  ];

  nativeBuildInputs = [ installShellFiles ];

  postInstall = ''
    installShellCompletion --cmd fsend \
      --bash <($out/bin/fsend completion bash) \
      --fish <($out/bin/fsend completion fish) \
      --zsh <($out/bin/fsend completion zsh)
  '';

  # The tests start servers, open sockets and touch the user's settings.
  doCheck = false;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Private end-to-end encrypted file transfer between two computers";
    homepage = "https://github.com/polius/fsend";
    changelog = "https://github.com/polius/fsend/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    platforms = lib.platforms.unix;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "fsend";
  };
})
