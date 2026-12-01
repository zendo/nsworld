{
  lib,
  fetchFromGitHub,
  rustPlatform,
  pkg-config,
  installShellFiles,
  patchelf,
  libxkbcommon,
  wayland,
  vulkan-loader,
  fontconfig,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "dusk";
  version = "0.1.5";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "rodneyosodo";
    repo = "dusk";
    tag = "v${finalAttrs.version}";
    hash = "sha256-cXNEExBySP4bTmZEEK/Hr0sTo8uBTdNTctrD1aJKmfw=";
  };

  cargoHash = "sha256-q1LWlfJI2N48nTiQa1KGlcy06tu94aT1lz6KQeeyxu0=";

  nativeBuildInputs = [
    pkg-config
    installShellFiles
    patchelf
  ];

  buildInputs = [
    libxkbcommon
    wayland
    vulkan-loader
    fontconfig
  ];

  # Rune's crates reach across the workspace for shared assets (`../../../rune/assets` from
  # rune-text), but `cargo vendor` flattens the workspace down to one directory per crate. Give
  # the expected path back as a link to the `rune` crate directory it names.
  postPatch = ''
    ln -s rune-0.0.1 "$cargoDepsCopy/source-git-0/rune"
  '';

  postInstall = ''
    installManPage man/dusk.1
    installShellCompletion --cmd dusk \
      --bash completions/dusk.bash \
      --fish completions/dusk.fish \
      --zsh completions/dusk.zsh
  '';

  # Rune dlopens Wayland, Vulkan and Fontconfig, so nothing in the ELF records them and fixup's
  # rpath shrinking would drop the paths. The Vulkan ICDs themselves still come from
  # /run/opengl-driver/share, where nixpkgs' vulkan-loader looks without any help.
  postFixup = ''
    patchelf --add-rpath "${
      lib.makeLibraryPath [
        wayland
        vulkan-loader
        fontconfig
      ]
    }" "$out/bin/dusk"
  '';

  meta = {
    description = "A logout and power menu for Wayland compositors";
    homepage = "https://github.com/rodneyosodo/dusk";
    changelog = "https://github.com/rodneyosodo/dusk/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "dusk";
  };
})
