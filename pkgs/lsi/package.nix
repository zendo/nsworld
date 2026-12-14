{
  lib,
  rustPlatform,
  fetchFromGitHub,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "lsi";
  version = "1.8.0";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "aissasell";
    repo = "lsi";
    tag = finalAttrs.version;
    hash = "sha256-LgzB9rZcbmKZnz1Bpwsq9lyzIOyBu+tCKUUmD7berWk=";
  };

  cargoHash = "sha256-qZfysHxIulNmigXNwsEQT+SwCBafqCh15jbFcmxc6eM=";

  # Tests spawn ffmpeg/ffprobe and drive the TUI through a pty.
  doCheck = false;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Interactive eza-like terminal file explorer with Nerd Fonts and themes";
    homepage = "https://github.com/aissasell/lsi";
    changelog = "https://github.com/aissasell/lsi/blob/${finalAttrs.src.tag}/CHANGELOG.md";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ zendo ];
    platforms = lib.platforms.unix;
    mainProgram = "lsi";
  };
})
