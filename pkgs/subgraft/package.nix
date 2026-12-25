{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchPnpmDeps,
  nodejs_24,
  pnpm_11,
  pnpmConfigHook,
  makeWrapper,
  coreutils,
  nix-update-script,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "subgraft";
  version = "0-unstable-2026-12-18";
  __structuredAttrs = true;

  # Upstream publishes no tags, so pin a commit.
  src = fetchFromGitHub {
    owner = "Fallensakura715";
    repo = "Sub-Graft";
    rev = "b17a94a888f520b653f67ced5f7c4b436aeea8a5";
    hash = "sha256-eZR4T7GqnsYd+0zJ8bbbSbxWYcK25jcLdzZoqqEO3E4=";
  };

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs) pname version src;
    pnpm = pnpm_11;
    fetcherVersion = 5;
    hash = "sha256-yCwz2tLTvgLJs8wn2II6VJBqWEH5siorHfkbzk7EMak=";
  };

  nativeBuildInputs = [
    nodejs_24
    pnpm_11
    pnpmConfigHook
    makeWrapper
  ];

  # Upstream requires Node >= 24.11 and pnpm 11.
  buildPhase = ''
    runHook preBuild
    pnpm build
    runHook postBuild
  '';

  # Only the server runs at runtime, so drop the Vite/Vue toolchain from the
  # installed tree. `postgres` and `yaml` are the only runtime dependencies.
  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib/subgraft
    cp -a package.json dist src $out/lib/subgraft/

    # Install a separate production-only tree; pruning the build tree in place
    # would leave the Vite/Tailwind binaries behind in the pnpm store.
    prodDeps=$(mktemp -d)
    cp -a package.json pnpm-lock.yaml pnpm-workspace.yaml "$prodDeps"/
    ( cd "$prodDeps" && pnpm install --prod --offline --frozen-lockfile --ignore-scripts )
    cp -a "$prodDeps/node_modules" $out/lib/subgraft/node_modules

    # The SQLite default would land next to the sources in the read-only store,
    # so fall back to the user (or the systemd StateDirectory) state directory.
    makeWrapper ${lib.getExe nodejs_24} $out/bin/subgraft \
      --add-flags $out/lib/subgraft/src/server/server.mjs \
      --set-default NODE_ENV production \
      --prefix PATH : ${lib.makeBinPath [ coreutils ]} \
      --run 'state_home="''${STATE_DIRECTORY:-''${XDG_STATE_HOME:-$HOME/.local/state}}/subgraft"; export SUBGRAFT_SQLITE_PATH="''${SUBGRAFT_SQLITE_PATH:-$state_home/subgraft.sqlite}"; mkdir -p "$(dirname "$SUBGRAFT_SQLITE_PATH")"'

    runHook postInstall
  '';

  doCheck = true;
  # The tests assert the Chinese error messages, and Node derives
  # `navigator.language` from the locale, so pin one instead of the default
  # "und" that the sandbox would otherwise produce.
  env.LANG = "zh_CN.UTF-8";
  checkPhase = ''
    runHook preCheck
    # The suite imports the generated Worker runtime (.runtime/worker).
    node src/scripts/prepare-worker.mjs
    pnpm test
    runHook postCheck
  '';

  passthru.updateScript = nix-update-script { extraArgs = [ "--version=branch" ]; };

  meta = {
    description = "Structured proxy config editor compiling to Clash, sing-box, Loon, Quantumult X, Shadowrocket and Xray";
    homepage = "https://github.com/Fallensakura715/Sub-Graft";
    license = lib.licenses.agpl3Plus;
    sourceProvenance = with lib.sourceTypes; [ fromSource ];
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ ];
    mainProgram = "subgraft";
  };
})
