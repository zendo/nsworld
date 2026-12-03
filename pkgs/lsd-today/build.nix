{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  git,
  oniguruma,
  zstd,
  libgit2,
  openssl,
  sqlite,
  makeWrapper,
  ffmpeg,
  ffmpegthumbnailer,
  librsvg,
  poppler-utils,

  # lsd shells out to whatever thumbnail helpers it finds on the PATH. On by
  # default because without them videos, PDFs and themed folder icons have no
  # thumbnails; turn it off to keep the closure small.
  withThumbnailers ? true,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "lsd";
  version = "0.1.28";

  src = fetchFromGitHub {
    owner = "vkpdeveloper";
    repo = "lsd";
    tag = "v${finalAttrs.version}";
    hash = "sha256-OTFdNeBvfyFZmRVvC7D9rCK7M7dtqkPm+M8M3K9A2pI=";
  };

  cargoHash = "sha256-PHkXocIzfXF2Ag+BCsQFbP5YGw5AQ0GD8WNzrR8aJjc=";

  nativeBuildInputs = [
    pkg-config
    makeWrapper
  ];

  # Code and JSON previews are colored by syntect's Oniguruma backend, archives
  # need libzstd, and the git status column links libgit2 (with https through
  # OpenSSL). All three are found through pkg-config.
  buildInputs = [
    oniguruma
    zstd
    libgit2
    openssl
    sqlite
  ];

  # The clutter test shells out to git; the tag tests keep tags in user
  # extended attributes, which the Nix build sandbox's filesystem doesn't
  # support (EOPNOTSUPP), so those cannot pass here.
  nativeCheckInputs = [ git ];
  checkFlags = [
    "--skip"
    "tags::tests"
    "--skip"
    "tui::tags::tests"
  ];

  # Upstream's release profile is fat LTO with one codegen unit, which over
  # this dependency tree multiplies sandbox build time for no real gain.
  postPatch = ''
    substituteInPlace Cargo.toml \
      --replace-fail 'lto = "fat"' 'lto = "thin"' \
      --replace-fail 'codegen-units = 1' 'codegen-units = 16'
  '';

  postInstall = lib.optionalString withThumbnailers ''
    wrapProgram $out/bin/lsd \
      --suffix PATH : ${
        lib.makeBinPath [
          ffmpeg
          ffmpegthumbnailer
          librsvg
          poppler-utils
        ]
      }
  '';

  meta = {
    description = "File manager for the terminal, with thumbnails, a preview pane and Quick Look";
    homepage = "https://lsd.today";
    downloadPage = "https://github.com/vkpdeveloper/lsd/releases";
    changelog = "https://github.com/vkpdeveloper/lsd/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    mainProgram = "lsd";
    platforms = lib.platforms.unix;
    maintainers = with lib.maintainers; [ zendo ];
  };
})
