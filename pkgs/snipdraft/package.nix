{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  wrapGAppsHook4,
  gtk4,
  cairo,
  tesseract,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "snipdraft";
  version = "0.1.1";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "kristianism";
    repo = "snipdraft";
    tag = "v${finalAttrs.version}";
    hash = "sha256-gaX9CPitZlQGNZTCPnqMYf92ytkZfXbR5f/pqbldjt4=";
  };

  cargoHash = "sha256-lDbtSqOBgf+vYFvfsybdQ+YP5BeZp6NDob2MVAdnjwc=";

  nativeBuildInputs = [
    pkg-config
    wrapGAppsHook4
  ];

  buildInputs = [
    gtk4
    cairo
  ];

  # OCR runs the system tesseract binary, so it has to be on PATH.
  preFixup = ''
    gappsWrapperArgs+=(--prefix PATH : ${lib.makeBinPath [ tesseract ]})
  '';

  postInstall = ''
    app_id=io.github.kristianism.Snipdraft

    install -Dm644 assets/$app_id.desktop \
      $out/share/applications/$app_id.desktop
    install -Dm644 assets/$app_id.metainfo.xml \
      $out/share/metainfo/$app_id.metainfo.xml
    install -Dm644 assets/icons/hicolor/scalable/apps/$app_id.svg \
      $out/share/icons/hicolor/scalable/apps/$app_id.svg
    install -d $out/share/icons/hicolor/scalable/actions
    install -m644 assets/icons/hicolor/scalable/actions/*.svg \
      $out/share/icons/hicolor/scalable/actions/
    install -Dm644 LICENSE $out/share/licenses/snipdraft/LICENSE
  '';

  # The tests need a live GTK display and an installed tesseract.
  doCheck = false;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Local-only native Linux screenshot capture, annotation, and OCR utility";
    homepage = "https://github.com/kristianism/snipdraft";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "snipdraft";
  };
})
