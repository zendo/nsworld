{
  lib,
  buildNpmPackage,
  fetchurl,
  fetchNpmDeps,
}:

buildNpmPackage (finalAttrs: {
  pname = "free-pi-cli";
  version = "0.6.37";
  __structuredAttrs = true;

  src = fetchurl {
    url = "https://registry.npmjs.org/free-pi-cli/-/free-pi-cli-${finalAttrs.version}.tgz";
    hash = "sha256-NvAI9hBS4i18aRewHWEihYRY+Gs7+0aVVD/KvhAU138=";
  };

  npmDeps = fetchNpmDeps {
    inherit (finalAttrs) src;
    hash = "sha256-W2jbPjt3rbHgklWjWCnxBIaK3QXm1yDk68zBg0jOPZs=";
  };

  # devDependencies use workspace:* which npm ci cannot resolve outside the monorepo.
  prePatch = ''
    npm pkg delete devDependencies scripts
  '';

  # dist is shipped prebuilt; the build script needs bun and scripts/ is not in the tarball.
  dontNpmBuild = true;

  # Dependencies ship source maps, type declarations, TS sources, tests and docs we never load.
  postInstall = ''
    deps="$out/lib/node_modules/$pname/node_modules"
    find "$deps" -type f \( \
      -name '*.map' -o -name '*.d.ts' -o -name '*.d.mts' -o -name '*.d.cts' \
      -o -name '*.ts' -o -name '*.mts' -o -name '*.cts' \
      -o -name '*.md' -o -name '*.markdown' \
    \) ! -name 'LICENSE*' -delete
    find "$deps" -type d \( \
      -name test -o -name tests -o -name __tests__ \
      -o -name example -o -name examples -o -name docs \
    \) -prune -exec rm -rf {} +
    find "$deps" -type d -empty -delete
  '';

  meta = {
    description = "Free AI coding agent for your terminal";
    homepage = "https://freepi.ai";
    downloadPage = "https://www.npmjs.com/package/free-pi-cli";
    license = lib.licenses.mit;
    platforms = lib.platforms.unix;
    sourceProvenance = with lib.sourceTypes; [ binaryBytecode ];
    mainProgram = "free-pi-cli";
  };
})
