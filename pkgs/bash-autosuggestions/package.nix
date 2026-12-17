{
  lib,
  stdenv,
  fetchFromGitHub,
  bashInteractive,
  nix-update-script,
  python3,
  readline,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "bash-autosuggestions";
  version = "0-unstable-2026-07-13";

  src = fetchFromGitHub {
    owner = "wallentx";
    repo = "bash-autosuggestions";
    rev = "d663277e5cb37259f49f69fa7455cc21946f4d39";
    hash = "sha256-l/bM57RQ9DQexCrvzefn3E1lqWJ/Mr5Ob/rVQa1Pbe4=";
  };

  buildInputs = [ readline ];

  buildPhase = ''
    runHook preBuild
    make all BASH_INCLUDE=${bashInteractive.dev}/include
    runHook postBuild
  '';

  nativeCheckInputs = [
    bashInteractive
    python3
  ];

  checkPhase = ''
    runHook preCheck
    tests/smoke.sh
    python3 tests/pty_smoke.py
    runHook postCheck
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 bash-autosuggestions.so \
      $out/lib/bash-autosuggestions/bash-autosuggestions.so
    install -Dm644 bash-autosuggestions.bash \
      $out/lib/bash-autosuggestions/bash-autosuggestions.bash
    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { extraArgs = [ "--version=branch" ]; };

  meta = {
    description = "Fish-like autosuggestions for Bash";
    homepage = "https://github.com/wallentx/bash-autosuggestions";
    platforms = lib.platforms.unix;
  };
})
