{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  ninja,
  pkg-config,
  libgit2,
  gtk3,
  gtk4,
  qt6,
  makeWrapper,
  git,
  git-lfs,
  openssh,
  curl,
  glib,
  gdk-pixbuf,
  libsecret,
  wayland,
  wayland-protocols,
  wayland-scanner,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "tortilla";
  # CMakeLists.txt still says 0.1.0 and this is its tag.
  version = "0.1.0-alpha";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "TurkeyMan";
    repo = "tortilla";
    tag = "v${finalAttrs.version}";
    hash = "sha256-rvVRwDvjQNmytV99kPFp7ljYYU/e5GKkVpzsjLq+qQ0=";
  };

  # The rapport submodule is Tortilla's own copy of its toolkit; its URL is
  # relative to the tortilla remote, which fetchgit can't follow here.
  rapport = fetchFromGitHub {
    owner = "TurkeyMan";
    repo = "rapport";
    rev = "82606803018d653b1af88b8aec6d73f4d664ab9f";
    hash = "sha256-kF5MZXpDVtLmyRsUfyqqOfUoLm1LEfdorik9icKZxDU=";
  };

  postUnpack = ''
    rm -rf source/rapport
    cp -r ${finalAttrs.rapport} source/rapport
  '';

  nativeBuildInputs = [
    cmake
    ninja
    pkg-config
    qt6.wrapQtAppsHook
    makeWrapper
    wayland-scanner
  ];

  buildInputs = [
    libgit2
    gtk3
    gtk4
    qt6.qtbase
    wayland
    wayland-protocols
  ];

  # dlopened on first use rather than linked, so nothing in the binary's
  # RUNPATH reaches them: HTTP (curl), the keychain (libsecret), GIO file
  # watching and image decoding (gdk-pixbuf on glib).
  dlopenedLibs = [
    curl
    glib
    gdk-pixbuf
    libsecret
  ];

  # What the binary runs from PATH: git itself, its LFS filter, and ssh.
  gitPath = lib.makeBinPath [
    git
    git-lfs
    openssh
  ];

  cmakeFlags = [
    (lib.cmakeBool "TORTILLA_FETCH_LIBGIT2" false)
    (lib.cmakeBool "RAPPORT_EXAMPLES" false)
    (lib.cmakeBool "RAPPORT_TESTS" false)
    (lib.cmakeBool "RAPPORT_REQUIRE_BACKENDS" true)
    # No Nautilus/Nemo/Caja/Thunar/Dolphin extension SDKs: this package is
    # the app only, so their extensions are skipped instead of fatal.
    (lib.cmakeBool "RAPPORT_REQUIRE_SHELL_EXTENSIONS" false)
  ];

  # The tests make their own repositories, so they need git on PATH and an
  # identity to commit with.
  nativeCheckInputs = [
    git
    git-lfs
    openssh
    # The tests decode the embedded PNG icons through the dlopened
    # gdk-pixbuf, which needs its loaders cache set up as well.
    gdk-pixbuf
  ];

  doCheck = true;
  preCheck = ''
    export GIT_AUTHOR_NAME=nixbld GIT_AUTHOR_EMAIL=nixbld@tortilla.invalid
    export GIT_COMMITTER_NAME=nixbld GIT_COMMITTER_EMAIL=nixbld@tortilla.invalid
    export HOME=$(mktemp -d)
    # Same libraries the installed program gets from its wrapper.
    export LD_LIBRARY_PATH=${lib.makeLibraryPath finalAttrs.dlopenedLibs}
  '';
  checkPhase = ''
    runHook preCheck
    for t in tortilla-tests tortilla-rebase-tests; do
      ./bin/$t "$(mktemp -d)"
    done
    runHook postCheck
  '';

  postFixup = ''
    # The binary runs `git` (and `git-lfs`, `ssh` through it) from PATH, and
    # finds the libraries it only dlopens through LD_LIBRARY_PATH.
    wrapProgram $out/bin/tortilla \
      --prefix PATH : ${finalAttrs.gitPath} \
      --suffix LD_LIBRARY_PATH : ${lib.makeLibraryPath finalAttrs.dlopenedLibs}
  '';

  meta = {
    description = "Fast, native git client with a TortoiseGit-style log and history tools";
    homepage = "https://github.com/TurkeyMan/tortilla";
    license = with lib.licenses; [
      gpl3Only
      mit
    ];
    sourceProvenance = with lib.sourceTypes; [ fromSource ];
    platforms = lib.platforms.linux;
    mainProgram = "tortilla";
  };
})
