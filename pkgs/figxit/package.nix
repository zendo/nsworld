{
  lib,
  stdenv,
  bun,
  cmake,
  ninja,
  pkg-config,
  fetchFromGitHub,
  fetchurl,
  qt6,
  kdePackages,
  nix-update-script,
}:

let
  version = "1.0.0-preview.13";

  # The signing key and spec format are baked into the engine, so the data
  # file is a fixed-output fetch from the matching specs release.
  specs = fetchurl {
    name = "figxit-specs";
    url = "https://github.com/en3sis/figxit-specs/releases/download/specs-20261229183203/figxit-specs";
    hash = "sha256-DC7dVsMjW8cy6DNjvaRPHdgz+eyPYo9FDRPjIyvXfqI=";
  };

  # The engine has no runtime npm dependencies; only bun build needs it.
  qtInputs = [
    qt6.qtbase
    qt6.qtsvg
    kdePackages.layer-shell-qt
    kdePackages.qtwayland
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "figxit";
  inherit version;

  src = fetchFromGitHub {
    owner = "en3sis";
    repo = "figxit";
    tag = "v${finalAttrs.version}";
    hash = "sha256-vWyWFMKMJpyYkm2BkP2CgBg9WmLRtEFde6CQTlpabbA=";
  };

  nativeBuildInputs = [
    bun
    cmake
    ninja
    pkg-config
    qt6.wrapQtAppsHook
  ];

  buildInputs = qtInputs;

  # Only the helper is a Qt app. wrapQtAppsHook would wrap figxit-engine too,
  # and the engine finds its share directory from its own ELF path.
  dontWrapQtApps = true;

  # Stripping removes the bundled JS embedded in the engine ELF.
  dontStrip = true;

  dontConfigure = true;

  buildPhase = ''
    runHook preBuild

    cmake -S helper-linux -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
    cmake --build build --target figxit-helper

    export HOME=$TMPDIR
    (cd engine && bun build --compile src/main.ts --outfile ../build/figxit-engine)

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    install -Dm755 build/figxit-helper $out/bin/figxit-helper
    install -Dm755 build/figxit-engine $out/bin/figxit-engine
    ln -s figxit-engine $out/bin/figxit

    mkdir -p $out/share/shell $out/share/icons $out/share/gnome
    cp -r shell/. $out/share/shell/
    cp -r helper/Resources/icons/. $out/share/icons/
    cp -r helper-linux/icons/. $out/share/icons/
    cp -r helper-linux/gnome/. $out/share/gnome/
    install -Dm644 ${specs} $out/share/specs-registry
    install -Dm644 install/install.sh $out/share/install.sh

    runHook postInstall
  '';

  postFixup = ''
    wrapQtApp $out/bin/figxit-helper
  '';

  passthru = {
    inherit specs;
    updateScript = nix-update-script { };
  };

  meta = {
    description = "Terminal autocomplete popup with inline and IDE-style lists";
    homepage = "https://github.com/en3sis/figxit";
    changelog = "https://github.com/en3sis/figxit/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.mit;
    mainProgram = "figxit";
    platforms = lib.platforms.linux;
  };
})
