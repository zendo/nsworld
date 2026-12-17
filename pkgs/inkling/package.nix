{
  lib,
  rustPlatform,
  fetchFromGitHub,
  sqlite,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "inkling";
  version = "0-unstable-2026-12-16";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "ParkerrDev";
    repo = "inkling";
    rev = "648f8b28efc9c7edffb0c878fc245bff5b972278";
    hash = "sha256-HOlkRYZf9gvnYbp8k3+8g9jXEy9Z1bfJxl+LPyBHDGA=";
  };

  cargoHash = "sha256-ZhCryWdcQ6OfnQE4EMsFhKeK+eBbTJ8YN/qCtGds23A=";

  buildInputs = [ sqlite ];

  # The pty tests drive real terminal tooling from /usr/bin, which the build
  # sandbox does not have.
  doCheck = false;

  passthru.updateScript = nix-update-script { extraArgs = [ "--version=branch" ]; };

  meta = {
    description = "Fish-like inline autosuggestions for bash, in Rust, with readline left alone";
    homepage = "https://github.com/ParkerrDev/inkling";
    changelog = "https://github.com/ParkerrDev/inkling/commits/${finalAttrs.src.rev}";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "inkling";
    platforms = lib.platforms.linux ++ lib.platforms.darwin;
  };
})
