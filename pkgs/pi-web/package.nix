{
  lib,
  buildNpmPackage,
  fetchurl,
  fetchNpmDeps,
  coreutils,
  nodejs,
}:

buildNpmPackage (finalAttrs: {
  pname = "pi-web";
  version = "0.25.0";
  __structuredAttrs = true;

  src = fetchurl {
    url = "https://registry.npmjs.org/@agegr/pi-web/-/pi-web-${finalAttrs.version}.tgz";
    hash = "sha256-ANd4nej5ok5wWDTQoHqTzKM1k0xlGljJZm7eCHlrsiQ=";
  };

  # The npm tarball ships without a lockfile, which fetchNpmDeps requires.
  packageLock = fetchurl {
    url = "https://raw.githubusercontent.com/agegr/pi-web/v${finalAttrs.version}/package-lock.json";
    hash = "sha256-hVTjz44mlz5iH3r/KP760THR2OvAKj186BLBEypbKvQ=";
  };

  postPatch = ''
    cp ${finalAttrs.packageLock} package-lock.json
  '';

  npmDeps = fetchNpmDeps {
    inherit (finalAttrs) src;
    inherit (finalAttrs) postPatch;
    hash = "sha256-CUKiuV1HqNGasIG0PjqjN0VCgPT8LcVGOXRR9sq2lu0=";
  };

  # .next is shipped prebuilt and the devDependencies needed for the build are
  # not resolvable from the tarball.
  dontNpmBuild = true;

  postInstall = ''
    deps="$out/lib/node_modules/@agegr/pi-web/node_modules"
    find "$deps" -type f \( -name '*.map' -o -name '*.d.ts' -o -name '*.d.mts' -o -name '*.d.cts' \) -delete
    find "$deps" -type d -empty -delete

    # node-pty ships native modules for every platform; only Unix ones can load.
    rm -rf "$deps"/node-pty/prebuilds/win32-*

    # pi-web rotates the Next preview secrets and lets Next write its cache, so
    # it cannot run from the read-only store: stage a writable copy of the app
    # on first launch and symlink node_modules back to the store.
    rm "$out/bin/pi-web"
    cat > "$out/bin/pi-web" <<EOF
    #!/bin/sh
    set -eu
    export PATH=${coreutils}/bin:\$PATH
    storeApp="$out/lib/node_modules/@agegr/pi-web"
    app="\''${XDG_DATA_HOME:-\$HOME/.local/share}/pi-web/app-${finalAttrs.version}"
    if [ ! -e "\$app/.ready" ]; then
      rm -rf "\$app"
      mkdir -p "\$app"
      cp -r "\$storeApp/.next" "\$storeApp/bin" "\$storeApp/public" \\
        "\$storeApp/package.json" "\$storeApp/next.config.ts" "\$app/"
      ln -s "\$storeApp/node_modules" "\$app/node_modules"
      chmod -R u+w "\$app"
      touch "\$app/.ready"
    fi
    exec ${nodejs}/bin/node "\$app/bin/pi-web.js" "\$@"
    EOF
    chmod +x "$out/bin/pi-web"
  '';

  meta = {
    description = "Web UI for the pi coding agent";
    homepage = "https://agegr.github.io/pi-web/";
    downloadPage = "https://www.npmjs.com/package/@agegr/pi-web";
    license = lib.licenses.mit;
    platforms = lib.platforms.unix;
    sourceProvenance = with lib.sourceTypes; [ binaryBytecode ];
    mainProgram = "pi-web";
  };
})
