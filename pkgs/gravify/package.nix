{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  makeWrapper,
  openssl,
  alsa-lib,
  libpulseaudio,
  fontconfig,
  libGL,
  libx11,
  libxcb,
  libxcursor,
  libxi,
  libxkbcommon,
  libxrandr,
  vulkan-loader,
  wayland,
  nix-update-script,
}:

let
  runtimeLibs = [
    alsa-lib
    fontconfig
    libGL
    libpulseaudio
    libx11
    libxcb
    libxcursor
    libxi
    libxkbcommon
    libxrandr
    openssl
    vulkan-loader
    wayland
  ];
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "gravify";
  version = "0.9.1";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "LoreanXavier";
    repo = "gravify";
    tag = "v${finalAttrs.version}";
    hash = "sha256-eMAYQjpQlU0HPLfFWbxwjf0ZdbdHpAZJ1XxN4xavpA4=";
  };

  cargoHash = "sha256-BE2Cr9kPdfhQ/NZe9YpCuO1dA69q1xvkR4aVP+R6hlE=";

  nativeBuildInputs = [
    pkg-config
    makeWrapper
  ];

  buildInputs = [
    openssl
    alsa-lib
    libpulseaudio
  ];

  cargoBuildFlags = [
    "-p"
    "gravify-app"
    "--bin"
    "gravify"
  ];

  # The tests need a display, a sound server and network.
  doCheck = false;

  # winit, wgpu and the audio backends load these shared objects with dlopen.
  postFixup = ''
    wrapProgram $out/bin/gravify \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs}
  '';

  postInstall = ''
    install -Dm644 assets/icon/gravify.png \
      $out/share/icons/hicolor/256x256/apps/gravify.png
    install -Dm644 assets/icon/gravify.svg \
      $out/share/icons/hicolor/scalable/apps/gravify.svg
    install -Dm644 LICENSE NOTICE.md THIRD_PARTY.md \
      -t $out/share/licenses/gravify

    mkdir -p $out/share/applications
    cat > $out/share/applications/gravify.desktop <<EOF
    [Desktop Entry]
    Type=Application
    Version=1.0
    Name=gravify
    Comment=Native Spotify desktop client
    Exec=gravify --protocol-uri=%u
    Icon=gravify
    Terminal=false
    Categories=Audio;Music;Player;AudioVideo;
    MimeType=x-scheme-handler/spotify;
    StartupWMClass=gravify
    EOF
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Native Spotify desktop client";
    homepage = "https://github.com/LoreanXavier/gravify";
    changelog = "https://github.com/LoreanXavier/gravify/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
    mainProgram = "gravify";
  };
})
