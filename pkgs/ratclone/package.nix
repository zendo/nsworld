{
  lib,
  rustPlatform,
  fetchFromGitHub,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "ratclone";
  version = "0.1.2";

  src = fetchFromGitHub {
    owner = "SyscallBrain";
    repo = "ratclone";
    tag = "v${finalAttrs.version}";
    hash = "sha256-4UCft8B07siAs4gv/UeP9cQ9TklNuJB4M3UkQACYeQc=";
  };

  cargoHash = "sha256-LHEvCAOyliS2BNI58Xjn72PP4eJMkWD+PiKDh7SEp6o=";

  # The wrapper test spawns a script whose shebang is /bin/sh and which execs
  # /usr/bin/env, neither of which exists in the build sandbox.
  checkFlags = [
    "--skip"
    "daemon_wrapper_excludes_inherited_credentials_and_remotes"
  ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Keyboard-driven terminal UI for rclone, with Vim keys";
    homepage = "https://github.com/SyscallBrain/ratclone";
    changelog = "https://github.com/SyscallBrain/ratclone/blob/${finalAttrs.src.tag}/CHANGELOG.md";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "ratclone";
  };
})
