{
  lib,
  buildGoModule,
  fetchFromGitHub,
  fetchurl,
  git,
  nodejs,
  nix-update-script,
}:

buildGoModule (finalAttrs: {
  pname = "px0";
  version = "0.1.21";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "px0-ai";
    repo = "px0";
    tag = "v${finalAttrs.version}";
    hash = "sha256-rOWJV6kEMHjnC0mEOGUeoB0HPOWk1Tv9OMRnRNk2Qvk=";
  };

  vendorHash = "sha256-GJAd0mo4s7ybFizzXvfT79CyDR/qC6BkbUtS/2y1XEI=";

  # web/vendor/ only ships a license file and px0 lazily fetches mermaid from a
  # CDN, so tests that serve that asset need it available at build time.
  mermaid = fetchurl {
    url = "https://cdn.jsdelivr.net/npm/mermaid@12.0.0/dist/mermaid.min.js";
    hash = "sha256-KPynrm68fte7Y73mMTanS/7xTylqV+QDZX7rizKDYHM=";
  };

  # web/app.js and web/workbench.js are gitignored build artifacts that get
  # go:embed-ed, so bundle them with upstream's dependency-free Node script.
  nativeBuildInputs = [
    nodejs
    git # required by the workbench integration tests
  ];

  preBuild = ''
    runHook prePreBuild
    node ./scripts/build-web.js
    runHook postPreBuild
  '';

  ldflags = [
    "-s"
    "-w"
    "-X main.version=${finalAttrs.version}"
  ];

  # Auto-update would swap the Nix store binary for an upstream download.
  postPatch = ''
    substituteInPlace main.go \
      --replace-fail 'go update.AutoUpdate(version)' '// disabled: binary is managed by Nix'
  '';

  # The vendor asset test reads a pre-compressed file from px0's own cache dir
  # instead of going to the CDN (the sandbox has no network).
  preCheck = ''
    export XDG_CACHE_HOME=$(mktemp -d)
    mkdir -p "$XDG_CACHE_HOME/px0/vendor"
    gzip -9 -c ${finalAttrs.mermaid} > "$XDG_CACHE_HOME/px0/vendor/mermaid-12.0.0.min.js.gz"
  '';

  checkFlags = [ "-short" ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Review workbench and speed-first IDE for AI-generated code";
    homepage = "https://github.com/px0-ai/px0";
    changelog = "https://github.com/px0-ai/px0/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    mainProgram = "px0";
  };
})
