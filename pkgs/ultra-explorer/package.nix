{
  lib,
  stdenvNoCC,
  fetchurl,
  squashfs-tools,
  autoPatchelfHook,
  makeWrapper,
  wrapGAppsHook3,
  alsa-lib,
  dbus,
  gdk-pixbuf,
  glib,
  glib-networking,
  gtk3,
  libayatana-appindicator,
  libsoup_3,
  librsvg,
  webkitgtk_4_1,
  gst_all_1,
  writeScript,
}:

let
  # Tauri's WebKitGTK view loads GStreamer and codecs at run time, so they are
  # not in the binary's DT_NEEDED and autoPatchelf cannot see them.
  runtimeLibs = [
    gtk3
    alsa-lib
    # Tray icon library is dlopen'd at startup, not linked.
    libayatana-appindicator
    glib-networking
    librsvg
    webkitgtk_4_1
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
    gst_all_1.gst-plugins-bad
    gst_all_1.gst-libav
  ];
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "ultra-explorer";
  version = "1.7.0";
  revision = "49";

  # Upstream only distributes Linux as a strict-confinement Snap. Revision and
  # snap id come from
  # curl -H 'X-Ubuntu-Series: 16' https://api.snapcraft.io/api/v1/snaps/details/ultra-explorer
  src = fetchurl {
    url = "https://api.snapcraft.io/api/v1/snaps/download/YenjEcqjt926YnvivZI1IPEL8pf5AngZ_${finalAttrs.revision}.snap";
    hash = "sha256-zAS+TgpnGQptGiaSL5YnaAgOzOwD0lX+zVUzlbtmBH8=";
  };

  __structuredAttrs = true;
  strictDeps = true;

  nativeBuildInputs = [
    squashfs-tools
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
  ];

  buildInputs = [
    alsa-lib
    dbus
    gdk-pixbuf
    glib
    glib-networking
    gtk3
    libsoup_3
    webkitgtk_4_1
  ];

  unpackPhase = ''
    runHook preUnpack
    unsquashfs -quiet -d squashfs-root "$src"
    runHook postUnpack
  '';

  sourceRoot = "squashfs-root";

  dontBuild = true;
  dontConfigure = true;
  dontStrip = true;
  dontWrapGApps = true;

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/lib/ultra-explorer" "$out/bin"
    # rclone is upstream's own build and is resolved by name from PATH.
    install -Dm755 usr/bin/ultra-desktop usr/bin/rclone -t "$out/lib/ultra-explorer"
    ln -s "$out/lib/ultra-explorer/ultra-desktop" "$out/bin/ultra-explorer"

    install -Dm644 meta/gui/icon.png \
      "$out/share/icons/hicolor/256x256/apps/ultra-explorer.png"

    install -Dm644 meta/gui/ultra-explorer.desktop \
      "$out/share/applications/ultra-explorer.desktop"
    substituteInPlace "$out/share/applications/ultra-explorer.desktop" \
      --replace-fail 'Icon=''${SNAP}/meta/gui/icon.png' 'Icon=ultra-explorer'

    runHook postInstall
  '';

  preFixup = ''
    wrapProgram "$out/lib/ultra-explorer/ultra-desktop" \
      "''${gappsWrapperArgs[@]}" \
      --prefix PATH : "$out/lib/ultra-explorer" \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeLibs}" \
      --prefix GST_PLUGIN_SYSTEM_PATH_1_0 : "${
        lib.makeSearchPathOutput "lib" "lib/gstreamer-1.0" [
          gst_all_1.gst-plugins-base
          gst_all_1.gst-plugins-good
          gst_all_1.gst-plugins-bad
          gst_all_1.gst-libav
        ]
      }"
  '';

  passthru.updateScript = writeScript "update-ultra-explorer" ''
    #!/usr/bin/env nix-shell
    #!nix-shell -i bash -p common-updater-scripts curl jq

    set -eu -o pipefail

    data=$(curl -fsSL -H 'X-Ubuntu-Series: 16' \
      'https://api.snapcraft.io/api/v1/snaps/details/ultra-explorer?fields=version,revision,download_sha512')

    version=$(jq -r .version <<<"$data")

    if [[ "x$UPDATE_NIX_OLD_VERSION" != "x$version" ]]; then
      revision=$(jq -r .revision <<<"$data")
      hash=$(nix --extra-experimental-features nix-command hash to-sri "sha512:$(jq -r .download_sha512 <<<"$data")")

      update-source-version "$UPDATE_NIX_ATTR_PATH" "$version" "$hash"
      update-source-version --ignore-same-hash --version-key=revision "$UPDATE_NIX_ATTR_PATH" "$revision" "$hash"
    fi
  '';

  meta = {
    description = "Dual-pane cloud file manager powered by rclone";
    homepage = "https://ultra-explorer.app";
    downloadPage = "https://snapcraft.io/ultra-explorer";
    license = lib.licenses.unfree;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    maintainers = with lib.maintainers; [ zendo ];
    mainProgram = "ultra-explorer";
    platforms = [ "x86_64-linux" ];
  };
})
