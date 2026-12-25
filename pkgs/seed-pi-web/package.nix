{
  lib,
  buildNpmPackage,
  fetchurl,
  fetchNpmDeps,
  jq,
  nodejs,
  pi-coding-agent,
}:

buildNpmPackage (finalAttrs: {
  pname = "seed-pi-web";
  version = "1.1.3";
  __structuredAttrs = true;

  lockfile = fetchurl {
    url = "https://raw.githubusercontent.com/rango886/seed-pi-web/v${finalAttrs.version}/package-lock.json";
    hash = "sha256-zQr2FY4MmxCE0hmgUwfyctKXXAdNg3ocOFIdaaM/9Q0=";
  };

  src = fetchurl {
    url = "https://registry.npmjs.org/seed-pi-web/-/seed-pi-web-${finalAttrs.version}.tgz";
    hash = "sha256-9aktXHCocrZobJqA5DHvCnOytOvzROmGg7rWSS4uNCY=";
  };

  # The npm tarball ships the prebuilt dist but no lockfile.
  postPatch = ''
    cp ${finalAttrs.lockfile} package-lock.json
    # devDependencies only build the prebuilt dist; keep them out of npmDeps.
    ${jq}/bin/jq 'del(.devDependencies)' package.json > p.tmp && mv p.tmp package.json
    ${jq}/bin/jq 'del(.packages[""].devDependencies) | .packages |= with_entries(select(.value.dev != true))' package-lock.json > l.tmp && mv l.tmp package-lock.json
  '';

  npmDeps = fetchNpmDeps {
    inherit (finalAttrs) src postPatch;
    hash = "sha256-/Y81ZiclxP4p1fgJpNnQXrgG+ZJLgQlaNWQoiZtsWuw=";
  };
  dontNpmBuild = true;
  makeWrapperArgs = [ "--prefix" "PATH" ":" (lib.makeBinPath [ nodejs pi-coding-agent ]) ];

  postInstall = ''
    nm="$out/lib/node_modules/seed-pi-web/node_modules"
    rm -rf "$nm"/node-pty/{prebuilds,deps,third_party,src,scripts,binding.gyp,typings,node-addon-api,build/{config.gypi,Makefile,*.mk,binding.Makefile}} \
      "$nm"/{node-addon-api,ag-psd/.v8-cache}
    find "$nm" -type f \( -name '*.map' -o -name '*.d.ts' -o -name '*.ts' -o -name '*.md' \) ! -name 'LICENSE*' -delete
    # nixpkgs installs the pi SDK as pi-monorepo; expose it under its package name.
    mkdir -p "$nm/@earendil-works"
    ln -s ${pi-coding-agent}/lib/node_modules/pi-monorepo "$nm/@earendil-works/pi-coding-agent"
  '';

  meta = {
    description = "Web UI for pi coding agent (RPC mode)";
    homepage = "https://github.com/rango886/seed-pi-web";
    license = lib.licenses.isc;
    platforms = lib.platforms.unix;
    sourceProvenance = with lib.sourceTypes; [ binaryBytecode ];
    mainProgram = "seed-pi-web";
  };
})
