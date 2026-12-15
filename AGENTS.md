## What This Is

One flake at the root. `modules/` is imported wholesale by `import-tree`, so every `modules/**/*.nix` is a flake-parts module — new files need no registration anywhere.

- **Machines** — `modules/hosts/<name>/configuration.nix` sets `flake.nixosConfigurations.<name>` (`svp`, `yoga`, `rmt`, `livecd`, `wsl`, `vms`). Rebuild with `just os switch`; it picks the host from the hostname.
- **Packages** — one dir per package in `pkgs/<name>/` holding a `package.nix` (plus per-package helpers or `update.sh` when the package needs them). `modules/flake/packages.nix` collects the whole dir with `packagesFromDirectoryRecursive`, so a new package shows up as `flake.packages.<system>.<name>` and needs no edit there.
- **Overlays** — `modules/flake/overlays.nix`: `additions` exports that same `pkgs/` dir, so packages are also in every `nixosConfigurations.*.pkgs`; input overlays are `bun2nix`, `llm-agents`, deploy-rs (lib only) and `multiverse`; `modifications` holds overrides (rclone-browser patch, `pythonPackagesExtensions`, `gnomeExtensions`, `qt6Packages`).
- **Entry points** — `flake.legacyPackages.<system>` is that same pkgs instance (`nix eval .#python3Packages.foo`), `flake.packages.default` is `fhs-run`, `flake.lib` is nixpkgs lib plus `lib.custom` (`recursiveMergeAttrs`, `rootPath`, `scanPaths`).

## Working rules

- Don't run `nix flake show`, and never `nixos-rebuild switch/test` without being asked.
- No home-manager: never ask whether to add something to home-manager. Always write plain NixOS modules.
- Keep it minimal: no dependencies nobody needs, no duplicated config. Reuse what the repo, nixpkgs or upstream already provides instead of re-declaring or re-implementing it.
- Expensive builds (Rust, Chromium-sized C++, full-system rebuilds): settle the whole change and estimate the time first, then ask before building; never change-then-build in a loop. Anything that may run past ~20 minutes goes in the background with a log — check its progress and report back instead of waiting silently.

## Local nixpkgs

Use local nixpkgs if you don't need newer ones.

Run: `nix flake metadata nixpkgs --json | jq -r '.path'` to get the path of local nixpkgs in store. Avoid requesting Github over and over again.

## No unbounded filesystem searches

MUST NOT perform an unbounded recursive filesystem search from `/` or `/nix/store`. Scope `find`, `grep -r`, `rg`, `fd`, etc. to the current project or another explicitly relevant directory.

If a host-wide search really seems necessary, ask user first.

## Bash

- Don't pipe command output through `head`/`tail` just to limit size — tools handle large output natively. Use them only when you really need the first/last lines, or are following a log with `tail -f`.
- Don't `2>/dev/null` a command whose failure matters — read the real error instead of retrying variants.
- Prefer the `read` tool to `cat`/`sed -n`/`awk` for reading files, and don't re-read unchanged content.

## Comments

Code comments are not a changelog: explain why the code exists, not what was edited. Keep them to one line and only where the code is not obvious; never re-add a comment the user deleted.

## Selfhosted services

One file per service in `modules/selfhosted/<name>.nix`; import-tree picks it up automatically.

- 模块里不启用任何东西：全部包进 `config = lib.mkIf config.services.<name>.enable { ... };`
  这个模块也会被不跑该服务的机器导入，注意别漏配置。
- 端口加在 `modules/myvars.nix`（`4CXX` 规则，序号顺延不复用），服务绑 `127.0.0.1:<port>`，
  在 `caddy.nix` 加 `reverse_proxy`，不开防火墙。上游没有监听地址的在注释里写明它固定 `0.0.0.0`。
- 先读上游模块：会删 UI 状态的选项（syncthing `overrideDevices/Folders`）、反代 Host 校验
  （`insecureSkipHostcheck`）、回调地址（`NEXTAUTH_URL`）、只在全新 state 目录跑的一次性
  初始化（influxdb2 `provision.initialSetup`，旧的未初始化库要 wipe）。`dataDir` 只是状态
  目录，不是同步路径白名单。

验证：未 `git add` 的文件用 `builtins.getFlake "path:/home/${id -un}/nsworld"` 评估（`.#` 读 git
快照会忽略它），用 `extendModules` + `mkForce false` 确认禁用时不漏配置；远程部署前先 `git add`。
