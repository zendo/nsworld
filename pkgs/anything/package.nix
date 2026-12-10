{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  makeWrapper,
  fontconfig,
  freetype,
  libglvnd,
  libx11,
  libxcb,
  libxcursor,
  libxi,
  libxkbcommon,
  libxrandr,
  tesseract,
  wayland,
  nix-update-script,
}:
let
  # x11rb, wl-clipboard-rs, winit and eframe resolve these with dlopen, so they
  # never appear in the ELF and the automatic RUNPATH does not cover them.
  dlopenedLibs = [
    fontconfig
    freetype
    libglvnd
    libx11
    libxcb
    libxcursor
    libxi
    libxkbcommon
    libxrandr
    wayland
  ];
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "anything";
  version = "0.4.2";

  src = fetchFromGitHub {
    owner = "prash-p";
    repo = "anything";
    tag = "v${finalAttrs.version}";
    hash = "sha256-pmRdM8M2/xAPzYadAuyw/f08/rajG2gyAX7Um8Y8+0I=";
  };

  cargoHash = "sha256-LQXFAZTJmGmUIhjrrbe/zUGIlqgI7UbyfbRnkbzc4cc=";

  nativeBuildInputs = [
    pkg-config
    makeWrapper
  ];

  buildInputs = dlopenedLibs;

  # The three programs of the workspace are all wanted: the desktop
  # application, the command line tool and the library they share.
  cargoBuildFlags = [
    "--workspace"
  ];

  # The OCR tests need a Tesseract with language data, which the build sandbox
  # does not have; the other engine tests only read bundled fixtures.
  doCheck = false;

  postInstall = ''
    install -Dm644 packaging/linux/anything.desktop \
      $out/share/applications/anything.desktop

    for size in 16 32 48 64 128 256 512; do
      install -Dm644 assets/icons/anything-$size.png \
        $out/share/icons/hicolor/''${size}x''${size}/apps/anything.png
    done
  '';

  postFixup = ''
    for program in anything anything-cli; do
      wrapProgram $out/bin/$program \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath dlopenedLibs} \
        --suffix PATH : ${lib.makeBinPath [ tesseract ]}
    done
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Instant desktop search over file names and the text inside documents";
    homepage = "https://github.com/prash-p/anything";
    changelog = "https://github.com/prash-p/anything/blob/${finalAttrs.src.tag}/CHANGELOG.md";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "anything";
  };
})
