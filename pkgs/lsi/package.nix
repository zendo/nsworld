{
  lib,
  rustPlatform,
  fetchFromGitHub,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "lsi";
  version = "1.9.0";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "aissasell";
    repo = "lsi";
    tag = finalAttrs.version;
    hash = "sha256-fsA8vjtz5+zn0xoeONGVNMZLW856t7M9xTcIICaRkiw=";
  };

  cargoHash = "sha256-LIkrcAl8p/wt3J8uqd9RUhfDQqwjHairZUUUXo+vgCE=";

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
