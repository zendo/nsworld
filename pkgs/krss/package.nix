{
  lib,
  stdenvNoCC,
  buildGoModule,
  fetchFromGitHub,
  bun,
  nodejs,
  makeWrapper,
  nix-update-script,
}:

let
  version = "1.4.6";

  # 前端依赖单独拉一次：bun install 要联网，固定输出哈希的派生里做，
  # 主派生构建时直接用这份 node_modules，离线也能跑 vite build。
  frontendDeps = stdenvNoCC.mkDerivation (finalAttrs: {
    pname = "krss-frontend-deps";
    inherit version;

    src = fetchFromGitHub {
      owner = "kue02";
      repo = "Krss";
      tag = "v${finalAttrs.version}";
      hash = "sha256-CeuSCIDd6HHoHu2rr9LexgQFesI/4DD0yJIfaiAQwAc=";
    };

    nativeBuildInputs = [ bun ];

    dontConfigure = true;
    dontFixup = true;

    outputHash = "sha256-oQtFemJoN/e0Az2ixKoYddM193osdE6PdcbPd//fyd4=";
    outputHashMode = "recursive";

    buildPhase = ''
      runHook preBuild

      export HOME=$TMPDIR/home
      export BUN_INSTALL_CACHE_DIR=$TMPDIR/bun-cache
      ( cd frontend && bun install --frozen-lockfile --no-progress )

      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall

      mkdir -p $out
      cp -a frontend/node_modules $out/node_modules

      runHook postInstall
    '';
  });
in
buildGoModule (finalAttrs: {
  pname = "krss";
  inherit version;

  src = fetchFromGitHub {
    owner = "kue02";
    repo = "Krss";
    tag = "v${finalAttrs.version}";
    hash = "sha256-CeuSCIDd6HHoHu2rr9LexgQFesI/4DD0yJIfaiAQwAc=";
  };

  modRoot = "backend";

  vendorHash = "sha256-OSK2F8l0GYgLCRqNavFAZy28zyeRKwJaqZj9hDocy58=";

  subPackages = [ "cmd/server" ];

  nativeBuildInputs = [
    bun
    nodejs
    makeWrapper
  ];

  # goModules 派生会继承 preBuild，那边不需要前端产物，清掉免得重复构建。
  overrideModAttrs = _: _: {
    preBuild = "";
  };

  # 前端产物不嵌进二进制，靠 KRSS_STATIC_DIR 指过去（见 wrapper）。
  preBuild = ''
    export HOME=$TMPDIR/home
    export BUN_INSTALL_CACHE_DIR=$TMPDIR/bun-cache
    cp -a ${frontendDeps}/node_modules ../frontend/node_modules
    chmod -R u+w ../frontend/node_modules
    patchShebangs --build ../frontend/node_modules
    ( cd ../frontend && bun run build )
  '';

  ldflags = [
    "-s"
    "-w"
  ];

  postInstall = ''
    mv $out/bin/server $out/bin/krss-server
    install -d $out/share/krss
    cp -a ../frontend/dist $out/share/krss/static
  '';

  postFixup = ''
    ln -s krss-server $out/bin/krss
    wrapProgram $out/bin/krss-server \
      --set-default KRSS_STATIC_DIR "$out/share/krss/static"
  '';

  doCheck = false;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Self-hosted RSS reader with AI summaries, automation rules and MCP support";
    homepage = "https://github.com/kue02/Krss";
    changelog = "https://github.com/kue02/Krss/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl2Only;
    maintainers = with lib.maintainers; [ zendo ];
    platforms = lib.platforms.linux;
    mainProgram = "krss";
  };
})
