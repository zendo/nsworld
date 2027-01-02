{
  lib,
  rustPlatform,
  fetchFromGitHub,
  fetchNpmDeps,
  fetchurl,
  runCommand,
  cargo-tauri,
  nodejs,
  npmHooks,
  pkg-config,
  wrapGAppsHook3,
  jq,
  moreutils,
  glib-networking,
  sqlite,
  webkitgtk_4_1,
  nix-update-script,
}:

let
  version = "0.22.1";

  espeakData = fetchurl {
    url = "https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/espeak-ng-data.tar.bz2";
    hash = "sha256-QTXM+C4fQGE0kcCHTUlFrp6ceECTPY4lpvngA9nr9TM=";
  };

  sherpaOnnxArchive = fetchurl {
    url = "https://github.com/k2-fsa/sherpa-onnx/releases/download/v2.0.4/sherpa-onnx-v2.0.4-linux-x64-static-lib.tar.bz2";
    name = "sherpa-onnx-v2.0.4-linux-x64-static-lib.tar.bz2";
    hash = "sha256-JrLcx9B4hb89BmLGVr1vi90k+D2tAk/q1osVcaugUu0=";
  };

  piperPhonemizeArchive = fetchurl {
    url = "https://github.com/csukuangfj/piper-phonemize/releases/download/v1.6.1/piper-phonemize-v1.6.1-linux-x64-static-lib.tar.bz2";
    name = "piper-phonemize-v1.6.1-linux-x64-static-lib.tar.bz2";
    hash = "sha256-Pisc/q/QAsA/TWUf7k2RlFpzAPyo7ctUOFjnwGpSz4k=";
  };

  archiveDir =
    name: archive:
    runCommand "readahead-${name}" { } ''
      mkdir -p "$out"
      ln -s ${archive} "$out/${name}"
    '';
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "readahead";
  inherit version;
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "TimurCravtov";
    repo = "Readahead";
    tag = "v${version}";
    hash = "sha256-sy8Z4vqu403aHnhyeVsBNPr8c1Z913ENwh/0rXIph1Q=";
  };

  cargoHash = "sha256-czizVRTrSkiSL+hvbChL7/xm4U8Pvyqj31S7EP/4klk=";

  npmDeps = fetchNpmDeps {
    inherit (finalAttrs) pname version src;
    hash = "sha256-c2nJM6aQ2sGXKffDzICSgM9Tgsv0nsED2nB85bdB1hU=";
  };

  cargoRoot = "src-tauri";
  buildAndTestSubdir = finalAttrs.cargoRoot;

  nativeBuildInputs = [
    cargo-tauri.hook
    jq
    moreutils
    nodejs
    npmHooks.npmConfigHook
    pkg-config
    wrapGAppsHook3
  ];

  buildInputs = [
    glib-networking
    sqlite
    webkitgtk_4_1
  ];

  postPatch = ''
    # Build the frontend once, from preBuild; Tauri must not run npm again.
    # The updater plugin is not useful in the Nix build.
    jq '
      del(.build.beforeBuildCommand) |
      .bundle.createUpdaterArtifacts = false
    ' src-tauri/tauri.conf.json | sponge src-tauri/tauri.conf.json

    # piper-phonemize-sys downloads its espeak-ng data at build time.
    substituteInPlace $cargoDepsCopy/*/piper-phonemize-sys-*/build.rs \
      --replace-fail 'let url = "https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/espeak-ng-data.tar.bz2";' \
        'let bytes = fs::read("${espeakData}")?;' \
      --replace-fail 'eprintln!("Downloading espeak-ng-data from {url}...");' '//' \
      --replace-fail 'let resp = ureq::get(url).call()?;' '//' \
      --replace-fail 'let mut bytes = Vec::new();' '//' \
      --replace-fail 'use std::io::Read;' '//' \
      --replace-fail 'resp.into_reader().read_to_end(&mut bytes)?;' '//'
  '';

  preBuild = ''
    # The -sys crates download prebuilt libs from GitHub at build time.
    export SHERPA_ONNX_ARCHIVE_DIR=${archiveDir "sherpa-onnx-v2.0.4-linux-x64-static-lib.tar.bz2" sherpaOnnxArchive}
    export PIPER_PHONEMIZE_ARCHIVE_DIR=${archiveDir "piper-phonemize-v1.6.1-linux-x64-static-lib.tar.bz2" piperPhonemizeArchive}

    npm run build
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Cross-platform ebook reader for EPUB, PDF, MOBI, FB2 and more";
    downloadPage = "https://github.com/TimurCravtov/Readahead/releases";
    homepage = "https://github.com/TimurCravtov/Readahead";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
    maintainers = with lib.maintainers; [ ];
    mainProgram = "readahead";
  };
})
