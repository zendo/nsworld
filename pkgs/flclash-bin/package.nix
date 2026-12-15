{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  perl,
  gtk3,
  libx11,
  nix-update-script,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "flclash";
  version = "0.9.6";
  __structuredAttrs = true;

  src = fetchurl {
    url = "https://github.com/concord-net/FlClash/releases/download/v${finalAttrs.version}/FlClash-${finalAttrs.version}-linux-amd64.deb";
    hash = "sha256-5evoepEy8BkieWygw2vryPV6Zp5myFPsLl5Qr6zu0jk=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
    perl
  ];

  buildInputs = [
    gtk3
    libx11
    stdenv.cc.cc.lib
  ];

  # Patched after autoPatchelf below, once the Core hash is known.
  dontAutoPatchelf = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin
    cp -a opt usr/share $out/

    # Only the Android bridge loads this; on desktop it has an unresolved libjvm.so.
    rm -f $out/opt/FlClash/lib/libdartjni.so

    makeWrapper $out/opt/FlClash/FlClash $out/bin/FlClash \
      --prefix LD_LIBRARY_PATH : "$out/opt/FlClash/lib:$out/opt/FlClash"

    runHook postInstall
  '';

  postFixup = ''
    autoPatchelf $out

    # The helper embeds the upstream Core checksum and both ping and start
    # verify against it. autoPatchelf rewrites the Core's interpreter and RPATH,
    # so align the helper constant and the manifest the app pings with to the
    # Core we actually ship.
    coreHash=$(sha256sum $out/opt/FlClash/FlClashCore | cut -d' ' -f1)
    oldHash=$(perl -ne 'print "$1\n" if /"coreSha256":"([0-9a-f]{64})"/' \
      $out/opt/FlClash/manifest.json)
    test -n "$oldHash"
    OLD_HASH="$oldHash" NEW_HASH="$coreHash" perl -0777 -pi -e \
      's/\Q$ENV{OLD_HASH}\E/$ENV{NEW_HASH}/g' \
      $out/opt/FlClash/manifest.json $out/opt/FlClash/FlClashHelperService
    grep -aqF "$coreHash" $out/opt/FlClash/manifest.json
    grep -aqF "$coreHash" $out/opt/FlClash/FlClashHelperService
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Multi-platform proxy client based on the Concord core";
    homepage = "https://github.com/concord-net/FlClash";
    downloadPage = "https://github.com/concord-net/FlClash/releases";
    changelog = "https://github.com/concord-net/FlClash/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "FlClash";
  };
})
