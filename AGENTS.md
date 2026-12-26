## What This Is

One flake at the root. `import-tree` pulls in `modules/` wholesale: drop a `.nix` file anywhere under it and it becomes a flake-parts module, no registration needed.

- **Machines** — `modules/hosts/<name>/configuration.nix` sets `flake.nixosConfigurations.<name>`. Rebuild with `just os switch`; it picks the host from the hostname.
- **Overlays** — `modules/flake/overlays.nix`: `additions` is the `pkgs/` dir above, plus input overlays and `modifications` for patching upstream packages. `deploy-rs` borrows only its lib and keeps the nixpkgs package, to avoid an extra build.
- **Packages** — one dir per package in `pkgs/<name>/package.nix`. `modules/flake/packages.nix` collects the whole dir with `packagesFromDirectoryRecursive` and the `additions` overlay exports the same dir, so a new package shows up as `flake.packages.<system>.<name>` and in every `nixosConfigurations.*.pkgs`.
- **Entry points** — `flake.legacyPackages.<system>` is that same pkgs instance (`nix eval .#python3Packages.foo`); `flake.lib` is nixpkgs lib plus `lib.custom`.

## Working rules

- Don't run `nix flake show`, and never `nixos-rebuild switch/test` without being asked.
- Validate cheaply before asking for a build: `nix eval --raw .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath` runs the whole module graph and every assert without building; `nix-instantiate --parse <file>.nix` checks one file's syntax.
- Change `flake.lock` only per input (`nix flake update <input>`); never hand-edit it or update all inputs at once.
- Run `nix fmt` before committing; only commit or push when asked.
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

One file per service in `modules/selfhosted/<name>.nix`; `import-tree` picks it up automatically. Every module is imported on every machine, so nothing may be enabled unconditionally.

- **Enable gating** — wrap all config in `config = lib.mkIf config.services.<name>.enable { ... };` so hosts that don't run the service get no config leaked into them.
- **Ports** — add the port to `modules/myvars.nix` (`4CXX` scheme: continue the sequence, never reuse a number). Services bind `127.0.0.1:<port>` and get a `reverse_proxy` in `caddy.nix`; no firewall openings. If upstream can't be told its listen address, note in a comment that it is fixed to `0.0.0.0`.
- **Read the upstream module first** — watch for options that wipe UI state (syncthing `overrideDevices/Folders`), reverse-proxy Host checks (`insecureSkipHostcheck`), callback URLs (`NEXTAUTH_URL`), and one-shot init that only runs on a fresh state dir (influxdb2 `provision.initialSetup`; an old uninitialized DB has to be wiped). `dataDir` is only the state directory, not a sync-path allowlist.
- **Verification** — evaluate files not yet `git add`ed with `builtins.getFlake "path:/home/${id -un}/nsworld"` (`.#` reads the git snapshot and ignores them); use `extendModules` + `mkForce false` to confirm nothing leaks when the service is disabled; `git add` before deploying remotely.
