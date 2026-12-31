{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  makeWrapper,
  alsa-lib,
  fontconfig,
  freetype,
  libGL,
  libx11,
  libxcursor,
  libxi,
  libxinerama,
  libxrandr,
  libxkbcommon,
  openssl,
  vulkan-loader,
  wayland,
  zlib,
  zstd,
  xdg-utils,
  zenity,
  nix-update-script,
}:

let
  runtimeLibs = [
    alsa-lib
    fontconfig
    freetype
    libGL
    libx11
    libxcursor
    libxi
    libxinerama
    libxrandr
    libxkbcommon
    openssl
    vulkan-loader
    wayland
    zlib
    zstd
  ];
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "rustify";
  version = "0.2.3";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "Davidonchik";
    repo = "rustify";
    tag = "v${finalAttrs.version}";
    hash = "sha256-I/1gLUve3qdRdBqHwkYOlzhphY3Wh3nzhVm1bkDAiBQ=";
  };

  cargoHash = "sha256-qA9XJbc4zsvUgcdHDWzBzSPCW1/ezrVW/UFzYz6apko=";

  cargoBuildFlags = [ "--workspace" ];

  # The tests need displays, a sound server and network.
  doCheck = false;

  # The build has no repository to ask;
  # empty on purpose.
  env.RUSTIFY_COMMIT = finalAttrs.src.rev or "";

  nativeBuildInputs = [
    pkg-config
    makeWrapper
  ];

  buildInputs = runtimeLibs;

  # winit, wgpu and the audio backends load these shared objects with dlopen.
  postFixup = ''
    for bin in Rustify rustify-cli; do
      [ -e "$out/bin/$bin" ] || continue
      wrapProgram $out/bin/$bin \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs} \
        --suffix PATH : ${
          lib.makeBinPath [
            xdg-utils
            zenity
          ]
        }
    done
  '';

  postInstall = ''
    install -Dm644 assets/rustify_logo.png \
      $out/share/icons/hicolor/512x512/apps/io.github.davidonchik.Rustify.png
    install -Dm644 packaging/linux/io.github.davidonchik.Rustify.desktop \
      $out/share/applications/io.github.davidonchik.Rustify.desktop
    install -Dm644 packaging/linux/io.github.davidonchik.Rustify.metainfo.xml \
      $out/share/metainfo/io.github.davidonchik.Rustify.metainfo.xml
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Independent native Spotify client with a Liquid Glass UI";
    homepage = "https://github.com/Davidonchik/rustify";
    changelog = "https://github.com/Davidonchik/rustify/releases/tag/v${finalAttrs.version}";
    license = with lib.licenses; [
      mit
      cc-by-nc-sa-40
    ];
    platforms = lib.platforms.linux;
    mainProgram = "Rustify";
  };
})
