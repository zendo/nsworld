{
  lib,
  rustPlatform,
  fetchFromGitHub,
  nix-update-script,
  makeWrapper,
  libarchive,
  _7zz,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "furl";
  version = "1.5.5";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "rockenrooster";
    repo = "Furl";
    tag = "v${finalAttrs.version}";
    hash = "sha256-U2bjAbkhLAEKONq/jvCgN0nNh7qSzY/BaO6jZlI1Y04=";
  };

  cargoHash = "sha256-WuhBBbPT2zmwBPFWJFw5WL6uqRgZkrIXZT2DORNrtyg=";

  nativeBuildInputs = [ makeWrapper ];

  # The workspace's app is Windows only; the command line tool is the Linux program.
  cargoBuildFlags = [
    "--package"
    "furl-cli"
  ];

  # The workspace tests build furl-app, whose build script errors on non-Windows.
  doCheck = false;

  # The binary dlopen()s libarchive.so.13 and 7z.so at runtime; it looks for 7z.so next to itself.
  postInstall = ''
    ln -s ${_7zz.lib}/lib/7z.so $out/bin/7z.so
    wrapProgram $out/bin/furl --prefix LD_LIBRARY_PATH : ${libarchive.lib}/lib
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Archiver with the .furl format, a command line tool and a Windows app";
    homepage = "https://github.com/rockenrooster/Furl";
    changelog = "https://github.com/rockenrooster/Furl/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    mainProgram = "furl";
    platforms = [ "x86_64-linux" ];
  };
})
