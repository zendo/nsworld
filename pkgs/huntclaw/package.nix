{
  lib,
  stdenv,
  fetchFromGitHub,
  zig_0_16,
  nix-update-script,
}:

let
  zig = zig_0_16;
in
stdenv.mkDerivation (finalAttrs: {
  pname = "huntclaw";
  version = "unstable-2026-12-03";

  src = fetchFromGitHub {
    owner = "tigerlang";
    repo = "huntclaw";
    rev = "4262b7fae1414c2c7480a59ea7ad849792e3e206";
    hash = "sha256-z6ulA2mQsshCtH3JHOg2IBKDBSnYMp88d22VW/v05r4=";
  };

  nativeBuildInputs = [ zig.hook ];

  strictDeps = true;

  __structuredAttrs = true;

  passthru.updateScript = nix-update-script { extraArgs = [ "--version=unstable" ]; };

  meta = {
    description = "Fast find-and-replace utility written in Zig";
    homepage = "https://github.com/tigerlang/huntclaw";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "huntclaw";
    inherit (zig.meta) platforms;
  };
})
