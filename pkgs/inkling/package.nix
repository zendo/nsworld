{
  lib,
  rustPlatform,
  fetchFromGitHub,
  bashInteractive,
  coreutils,
  git,
  gnugrep,
  procps,
  util-linux,
  sqlite,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "inkling";
  version = "0-unstable-2026-12-15";
  __structuredAttrs = true;

  # Upstream tags nothing yet; pinned to master.
  src = fetchFromGitHub {
    owner = "ParkerrDev";
    repo = "inkling";
    rev = "648f8b28efc9c7edffb0c878fc245bff5b972278";
    hash = "sha256-HOlkRYZf9gvnYbp8k3+8g9jXEy9Z1bfJxl+LPyBHDGA=";
  };

  cargoHash = "sha256-ZhCryWdcQ6OfnQE4EMsFhKeK+eBbTJ8YN/qCtGds23A=";

  # Nix's cargo hook points libsqlite3-sys at the system SQLite instead of the
  # bundled copy rusqlite asks for.
  buildInputs = [ sqlite ];

  # The pty tests type real commands into a sandboxed shell.
  nativeCheckInputs = [
    bashInteractive
    coreutils
    git
    gnugrep
    procps
    util-linux
  ];

  # The test sandbox gives its shell a fixed /usr/bin:/bin PATH, which has none
  # of those tools in the Nix build sandbox; keep the build's own PATH as well.
  postPatch = ''
    substituteInPlace tests/support/sandbox.rs \
      --replace-fail '"{}:{}:/usr/local/bin:/usr/bin:/bin",' \
        '"{}:{}:{}:/usr/local/bin:/usr/bin:/bin",' \
      --replace-fail 'bin.display(),' \
        'bin.display(), std::env::var("PATH").unwrap_or_default(),'
  '';

  passthru.updateScript = nix-update-script { extraArgs = [ "--version=unstable" ]; };

  meta = {
    description = "Fish-like inline autosuggestions for bash, in Rust, with readline left alone";
    homepage = "https://github.com/ParkerrDev/inkling";
    changelog = "https://github.com/ParkerrDev/inkling/commits/${finalAttrs.src.rev}";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "inkling";
    platforms = lib.platforms.linux;
  };
})
