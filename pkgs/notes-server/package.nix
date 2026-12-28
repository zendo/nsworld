{
  lib,
  stdenv,
  buildGoModule,
  fetchFromForgejo,
  fetchPnpmDeps,
  nodejs_26,
  pnpm_12,
  pnpmConfigHook,
  pnpmBuildHook,
  nix-update-script,
}:

let
  version = "1.11.0";

  src = fetchFromForgejo {
    domain = "jonasled.dev";
    owner = "jonasled";
    repo = "notes";
    tag = "v${version}";
    hash = "sha256-q7pGouiD/GwlM4MkHjgJvb003ARC+Qn/o6IySSTrmW4=";
  };

  sourceRoot = "${src.name}/frontend";

  frontend = stdenv.mkDerivation (finalAttrs: {
    pname = "notes-frontend";
    inherit version src sourceRoot;

    pnpmDeps = fetchPnpmDeps {
      inherit (finalAttrs) pname version src sourceRoot;
      pnpm = pnpm_12;
      fetcherVersion = 5;
      hash = "sha256-JUmZ0JJXsjWhA8iOGinwXtoN1jAiVui2QhiMlraQTu4=";
    };

    nativeBuildInputs = [
      nodejs_26
      pnpm_12
      pnpmConfigHook
      pnpmBuildHook
    ];

    preBuild = ''
      echo ${version} > .version
    '';

    installPhase = ''
      runHook preInstall
      cp -r dist $out
      runHook postInstall
    '';
  });
in
buildGoModule (finalAttrs: {
  pname = "notes-server";
  inherit version src;
  __structuredAttrs = true;

  vendorHash = "sha256-2ny7UKk0KrXzMgGIP8o3gc6WNTEXKhMqGdzNEX7x3jU=";

  modRoot = "backend";
  subPackages = [ "." ];

  # Upstream ships a static binary with the pure-Go SQLite driver.
  env.CGO_ENABLED = 0;

  # Serve the web app from the binary.
  tags = [ "embed_frontend" ];

  ldflags = [
    "-s"
    "-w"
    "-X main.version=${version}"
  ];

  postPatch = ''
    cp -r --no-preserve=mode ${frontend}/* backend/api/web/
  '';

  # The built binary is named after the module directory (backend).
  postInstall = ''
    mv $out/bin/backend $out/bin/notes-server
  '';

  # Tests start local servers and network services.
  doCheck = false;

  passthru = {
    inherit frontend;
    updateScript = nix-update-script { };
  };

  meta = {
    description = "Self-hosted notes sync server with sharing, collaboration and encryption";
    homepage = "https://jonasled.dev/jonasled/notes";
    changelog = "https://jonasled.dev/jonasled/notes/releases/tag/v${version}";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.unix;
    mainProgram = "notes-server";
  };
})
