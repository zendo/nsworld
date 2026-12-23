set shell := ["bash", "-eu", "-o", "pipefail", "-c"]
# set quiet

host := `uname -n`
user := `id -un`
home_dir := env_var('HOME')

[private]
_default:
    @just --choose --unsorted

# j os build/switch/boot/test --install-bootloader
os *args:
    nixos-rebuild \
      --sudo \
      --flake .\#"{{ host }}" \
      --log-format internal-json \
      {{ args }} 2>&1 | rom && \
      dix last

diff:
    nix profile diff-closures --profile /nix/var/nix/profiles/system

gc:
    sudo nix-collect-garbage -d && \
    sudo /run/current-system/bin/switch-to-configuration boot

up:
    #!/usr/bin/env bash
    set -euo pipefail
    rev() {
        jq -r '.nodes[.nodes.root.inputs.nixpkgs].locked.rev' flake.lock
    }
    before=$(rev)
    nix flake update --commit-lock-file
    after=$(rev)
    [[ "$before" == "$after" ]] && { echo -e "\n✅ Nixpkgs is already up to date."; exit 0; }
    url="https://diffshub.com/NixOS/nixpkgs/compare/${before:0:12}...${after:0:12}"
    echo -e "\n🔍 Nixpkgs Comparing changes: $url"
    git commit --amend --quiet \
        -m "🚀 $(git log -1 --pretty=%B)" \
        -m "🔍 Nixpkgs Comparing changes: $url"

commit-dix:
    git commit --allow-empty -m "📦 host.{{ host }}: Update details" \
        -m "$(dix last)"

is-pkgs-update:
    #!/usr/bin/env bash
    set -euo pipefail
    check() {
      local name=${1#pkgs/} ver owner repo tag body
      name=${name%/package.nix}
      body=$(grep -v '^[[:space:]]*#' "$1")
      ver=$(grep -m1 -oP 'version = "\K[^"]+' <<<"$body" || true); ver=${ver:--}
      owner=$(grep -m1 -oP 'owner = "\K[^"]+' <<<"$body" || true)
      repo=$(grep -m1 -oP 'repo = "\K[^"]+' <<<"$body" || true)
      [[ -n $owner && -n $repo ]] || read -r owner repo < <(grep -m1 -oP 'github\.com/\K[^/"]+/[^/"]+' <<<"$body" | tr / ' ') || true
      [[ -n $owner && -n $repo ]] || return 0

      tag=$(gh api --cache 1h "repos/$owner/$repo/releases/latest" --jq .tag_name 2>/dev/null) || tag=''
      [[ -n $tag ]] || tag=$(gh api --cache 1h "repos/$owner/$repo/tags" --jq '.[0].name' 2>/dev/null) || tag=''
      tag=$(sed 's/^[^0-9]*//' <<<"$tag")

      [[ -n $tag ]] || { printf '%-30s %-20s ?\n' "$name" "$ver"; return; }
      [[ $tag != "$ver" ]] || return 0
      [[ $(printf '%s\n%s\n' "$ver" "$tag" | sort -V | tail -1) == "$tag" ]] && s='⬆️' || s='?'
      printf '%-30s %-20s %-18s %s\n' "$name" "$ver" "$tag" "$s"
    }
    export -f check
    ls -d pkgs/*/package.nix | xargs -P8 -I{} bash -c 'check "$@"' _ {} | sort

[group('emacs')]
emacs-ob-tangle:
    emacs -Q --batch \
      -l org \
      --eval '(setq vc-follow-symlinks nil)' \
      --eval '(org-babel-tangle-file "~/.config/emacs/all-emacs.org")'

[group('emacs')]
emacs-ob-tangle-doom:
    emacs -Q --batch \
      -l org \
      --eval '(setq vc-follow-symlinks nil)' \
      --eval '(org-babel-tangle-file "~/.config/doom/config.org")'

[group('selfhosted')]
selfhosted-domains:
    #!/usr/bin/env bash
    set -euo pipefail
    cfg=.\#"nixosConfigurations.svp.config"
    nix eval --json "$cfg" --apply '
      c: builtins.attrNames c.services.caddy.virtualHosts' \
      | jq -r 'map(sub("^https?://"; "")) | map(select(test("^[A-Za-z0-9.-]+$"))) | sort | .[], "192.168.2.30"' \
      | paste -sd'/' - \
      | sed 's|^|/|'

[group('desktop')]
gnome-reset-dconf:
    #!/usr/bin/env bash
    keys=(
      /org/gnome/desktop/interface/cursor-theme
      /org/gnome/desktop/interface/icon-theme
      /org/gnome/desktop/interface/font-name
      /org/gnome/desktop/interface/document-font-name
      /org/gnome/desktop/interface/monospace-font-name
      /org/gnome/desktop/peripherals/mouse/cursor-size
      /org/gnome/desktop/sound/theme-name
      # /org/gnome/desktop/wm/preferences/button-layout
    )
    for k in "${keys[@]}"; do
      dconf reset "$k" 2>/dev/null || true
    done
    for k in "${keys[@]}"; do
      v=$(dconf read "$k" 2>/dev/null || true)
      printf '%-22s %s\n' "${k##*/}" "${v:-（空 = 用系统默认）}"
    done
