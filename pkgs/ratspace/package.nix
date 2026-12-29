{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  wayland,
  wayland-protocols,
  libxkbcommon,
  libinput,
  libgbm,
  libdrm,
  udev,
  seatd,
  fontconfig,
  libglvnd,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "ratspace";
  version = "0.5.0";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "orhun";
    repo = "ratspace";
    tag = "v${finalAttrs.version}";
    hash = "sha256-UpzHzaRUKzqIjxKDkglbUcXQLkxNWRVphDujAYnKLnA=";
  };

  cargoHash = "sha256-q+++JzToVLl+1s3Fr4oCLmPQ0IzRzmSjiURb9VOcvas=";

  nativeBuildInputs = [ pkg-config ];

  buildInputs = [
    wayland
    wayland-protocols
    libxkbcommon
    libinput
    libgbm
    libdrm
    udev
    seatd
    fontconfig
  ];

  # smithay's use_system_lib dlopens the unversioned libwayland-server.so
  postFixup = ''
    patchelf --add-rpath ${lib.makeLibraryPath [ wayland libglvnd ]} $out/bin/ratspace
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Your terminals and apps, together in one space";
    homepage = "https://github.com/orhun/ratspace";
    changelog = "https://github.com/orhun/ratspace/releases/tag/v${finalAttrs.version}";
    license = with lib.licenses; [ mit asl20 ];
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "ratspace";
  };
})
