{
  lib,
  stdenv,
  fetchgit,
  makeWrapper,
  gobject-introspection,
  wrapGAppsHook4,
  fontconfig,
  adwaita-icon-theme,
  gsettings-desktop-schemas,
  gtk4,
  libadwaita,
  python3,
  nix-update-script,
}:

let
  pythonEnv = python3.withPackages (ps: [ ps.pygobject3 ]);
in
stdenv.mkDerivation (finalAttrs: {
  pname = "ratio";
  # Upstream tagged v1.0.6; main already carries the 1.0.7 release metadata.
  version = "1.0.6-unstable-2026-10-20";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchgit {
    url = "https://codeberg.org/markwyner/ratio-for-linux.git";
    rev = "b3fe2a49a6ecc660d2a7b291608d1f7e550e3fd5";
    hash = "sha256-S2DQoIIs7p37cZUPLH4MM/ohiDDOafnQH2tG5I+yfms=";
  };

  nativeBuildInputs = [
    gobject-introspection
    makeWrapper
    wrapGAppsHook4
  ];

  buildInputs = [
    adwaita-icon-theme
    fontconfig # front.py dlopens libfontconfig to register the bundled Inter font
    gsettings-desktop-schemas
    gtk4
    libadwaita
    pythonEnv
  ];

  dontBuild = true;

  installPhase = ''
    runHook preInstall

    make install PREFIX=$out

    # Upstream's launcher calls whatever python3 is on PATH; point it at our
    # PyGObject environment instead.
    rm -f $out/bin/ratio
    makeWrapper ${pythonEnv}/bin/python3 $out/bin/ratio \
      --add-flags $out/share/ratio/ratio.py \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ fontconfig ]}

    install -Dm644 LICENSE.txt $out/share/licenses/ratio/LICENSE.txt

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { extraArgs = [ "--version=branch" ]; };

  meta = {
    description = "WCAG color contrast checker";
    homepage = "https://ratioapp.markwyner.com";
    changelog = "https://codeberg.org/markwyner/ratio-for-linux/commits/${finalAttrs.src.rev}";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
    mainProgram = "ratio";
    maintainers = with lib.maintainers; [ zendo ];
  };
})
