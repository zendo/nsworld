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
  version = "0.6.0";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "orhun";
    repo = "ratspace";
    tag = "v${finalAttrs.version}";
    hash = "sha256-w591xwmfUI8I+9Tn+u8qmv1+iL45KE60OwWWi83ugn0=";
  };

  cargoHash = "sha256-uxnZAU5iNYL75v+hCK5DwO8Yh0LH1lMWab7pZUWKQAk=";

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
