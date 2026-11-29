{
  lib,
  stdenvNoCC,
  buildGoModule,
  fetchFromGitHub,
  fetchPnpmDeps,
  pnpmConfigHook,
  pnpmBuildHook,
  pnpm_12,
  nodejs,
  git,
  nix-update-script,
}:
let
  pnpm = pnpm_12;
in
buildGoModule (finalAttrs: {
  pname = "fusion";
  version = "1.3.2";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "0x2E";
    repo = "fusion";
    tag = "v${finalAttrs.version}";
    hash = "sha256-dEblOBZCJJmxzhhGdaEh3pGnzxWJWuKkmGj00MUKg1k=";
  };

  vendorHash = "sha256-SImLr9AKkXuhvT/2dEB0V0X40ZYeUSYA9goPzqFQZso=";

  modRoot = "backend";
  subPackages = [ "cmd/fusion" ];
  env.CGO_ENABLED = "0";

  frontend = stdenvNoCC.mkDerivation {
    pname = "fusion-frontend";
    inherit (finalAttrs) version src;

    pnpmDeps = fetchPnpmDeps {
      inherit (finalAttrs) src;
      pname = "fusion-frontend";
      version = finalAttrs.version;
      sourceRoot = "${finalAttrs.src.name}/frontend";
      inherit pnpm;
      fetcherVersion = 5;
      hash = "sha256-TUfSneV8q2cjjRLCFDueTRAWck2JW+ftvvAHa4l7ZdY=";
    };
    pnpmRoot = "frontend";

    nativeBuildInputs = [
      nodejs
      pnpmConfigHook
      pnpmBuildHook
      pnpm
      git
    ];

    # vite.config.ts bakes `__APP_VERSION__` in from `git describe`, which the
    # source tarball has no history for; without a tag the settings dialog
    # shows "unknown", so hand the build a throwaway repo tagged like upstream.
    preBuild = ''
      git -c init.defaultBranch=main init -q .
      git -c user.name=nix -c user.email=nix@localhost commit -qm "nix build" --allow-empty
      git tag "v${finalAttrs.version}"
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p "$out"
      cp -r frontend/dist "$out/dist"
      runHook postInstall
    '';
  };

  preBuild = ''
    mkdir -p internal/web/dist
    cp -r ${finalAttrs.frontend}/dist/. internal/web/dist/
  '';

  ldflags = [
    "-s"
    "-w"
  ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "A lightweight, self-hosted friendly RSS reader";
    homepage = "https://github.com/0x2E/fusion";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "fusion";
    platforms = lib.platforms.linux;
  };
})
