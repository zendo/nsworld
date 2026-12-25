{
  lib,
  buildNpmPackage,
  fetchurl,
  fetchFromGitHub,
  fetchNpmDeps,
  coreutils,
  nodejs,
}:

buildNpmPackage (finalAttrs:
  let
    # Upstream source: provides the lockfile (the npm tarball has none) and the
    # pruning script upstream uses for its desktop packages.
    upstream = fetchFromGitHub {
      owner = "agegr";
      repo = "pi-web";
      tag = "v${finalAttrs.version}";
      hash = "sha256-FNQJ5jzufoQy4IoGvX9rpvuAcBleyFPf4W0tJeXjN7c=";
    };
  in
  {
    pname = "pi-web";
    version = "0.25.0";
    __structuredAttrs = true;

    src = fetchurl {
      url = "https://registry.npmjs.org/@agegr/pi-web/-/pi-web-${finalAttrs.version}.tgz";
      hash = "sha256-ANd4nej5ok5wWDTQoHqTzKM1k0xlGljJZm7eCHlrsiQ=";
    };

    postPatch = ''
      cp ${upstream}/package-lock.json package-lock.json
    '';

    npmDeps = fetchNpmDeps {
      inherit (finalAttrs) src;
      inherit (finalAttrs) postPatch;
      hash = "sha256-CUKiuV1HqNGasIG0PjqjN0VCgPT8LcVGOXRR9sq2lu0=";
    };

    # .next is shipped prebuilt and the devDependencies needed for the build are
    # not resolvable from the tarball.
    dontNpmBuild = true;
    npmInstallFlags = [ "--omit=dev" ];

    postInstall = ''
      app="$out/lib/node_modules/@agegr/pi-web"
      deps="$app/node_modules"

      # Hoist dependencies to lib/node_modules, the layout upstream's
      # slim-next.mjs expects; Node resolves it from the app just the same.
      shopt -s dotglob
      mv "$deps"/* "$out/lib/node_modules/"
      shopt -u dotglob
      rmdir "$deps"

      ${nodejs}/bin/node ${upstream}/packaging/slim-next.mjs "$out/lib/node_modules"

      # Upstream leaves these to its desktop build scripts.
      rm -rf "$out/lib/node_modules/next/dist/docs" \
        "$out/lib/node_modules/node-pty/prebuilds"/win32-*

      find "$out/lib/node_modules" -type f \( -name '*.map' -o -name '*.d.ts' -o -name '*.d.mts' -o -name '*.d.cts' \) -delete
      find "$out/lib/node_modules" -type d -empty -delete

      # pi-web rotates the Next preview secrets and lets Next write its cache, so
      # it cannot run from the read-only store: stage a writable copy of the app
      # on first launch and symlink node_modules back to the store.
      # Key the staging dir by store path so rebuilds at the same version do not
      # reuse a copy whose node_modules points at an old store path.
      appKey="$(basename "$out" | cut -d- -f1)-${finalAttrs.version}"
      rm "$out/bin/pi-web"
      cat > "$out/bin/pi-web" <<EOF
      #!/bin/sh
      set -eu
      export PATH=${coreutils}/bin:\$PATH
      storeApp="$out/lib/node_modules/@agegr/pi-web"
      app="\''${XDG_DATA_HOME:-\$HOME/.local/share}/pi-web/app-$appKey"
      if [ ! -e "\$app/.ready" ]; then
        rm -rf "\$app"
        mkdir -p "\$app"
        cp -R "\$storeApp/." "\$app/"
        ln -s "$out/lib/node_modules" "\$app/node_modules"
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
