{
  flake.modules.nixos.services =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.mods.eidos;

      # install-shortcuts.py talks to kglobalaccel through GObject introspection.
      python = pkgs.python3.withPackages (ps: [ ps.pygobject3 ]);

      # The OSD setting is the one thing both the setup and the cleanup touch.
      kread = "${pkgs.kdePackages.kconfig}/bin/kreadconfig6";
      kwrite = "${pkgs.kdePackages.kconfig}/bin/kwriteconfig6";

      # Only the removal half of that script, copied out of the package so a
      # machine that has Eidos switched off does not carry its whole closure
      # just to put KDE's keys back.
      removeShortcuts = pkgs.runCommand "eidos-shortcuts-remove" { } ''
        install -Dm755 ${pkgs.eidos}/share/eidos/scripts/install-shortcuts.py $out/bin/remove-shortcuts
      '';

      # Upstream registers the shortcuts from its installer, after copying the
      # shell in. Here the copy is a store path that changes with every rebuild,
      # and kglobalaccel (a part of KWin, so not something this unit can order
      # itself after) is not ready the moment the session target is reached, so
      # the first attempt can report FAILED for every key. The script only
      # rewrites what differs and re-registers only what kglobalaccel is not
      # already listening for, which makes retrying it cheap.
      registerShortcuts = pkgs.writeShellScript "eidos-register-shortcuts" ''
        # A failed run is either a traceback (no session bus yet, exit 1) or a
        # line per key marked FAILED (kglobalaccel not grabbing yet, exit 0).
        for attempt in {1..10}; do
          if out="$(${python}/bin/python3 ${pkgs.eidos}/share/eidos/scripts/install-shortcuts.py 2>&1)" \
            && ! grep -q FAILED <<< "$out"; then
            printf '%s\n' "$out"
            exit 0
          fi
          printf 'attempt %s did not stick:\n%s\n' "$attempt" "$out" >&2
          [ "$attempt" = 10 ] || sleep 2
        done
        exit 1
      '';

      # The rest of what upstream's installer does to KDE, done again at each
      # start because every rebuild moves Eidos to a new store path.
      startSetup = pkgs.writeShellScript "eidos-start-setup" ''
        set -u
        data="''${XDG_DATA_HOME:-$HOME/.local/share}"
        # kservice and plasma-workspace are what the lock screen script calls;
        # bash is needed to start it.
        export PATH="${
          lib.makeBinPath [
            pkgs.bash
            pkgs.coreutils
            pkgs.systemd
            pkgs.kdePackages.kconfig
            pkgs.kdePackages.kservice
            pkgs.kdePackages.plasma-workspace
          ]
        }"

        # Quickshell names its state directory after the config path, and every
        # rebuild moves Eidos to a new store path. Running the shell from this
        # symlink keeps the pins and the rest of the settings across updates.
        mkdir -p "$data/eidos"
        ln -sfn "${pkgs.eidos}/share/eidos" "$data/eidos/shell"

        # Eidos shows its own volume and brightness popups, so KDE's are turned
        # off, keeping the old value for the cleanup unit below to put back.
        if [ -z "$(${kread} --file plasmarc --group OSD --key EidosSaved)" ]; then
          was="$(${kread} --file plasmarc --group OSD --key Enabled)"
          ${kwrite} --file plasmarc --group OSD --key EidosSaved "''${was:-unset}"
          ${kwrite} --file plasmarc --group OSD --key Enabled --type bool false
        fi

        # If the Eidos lock screen is in use, recopy it from this build: upstream
        # refreshes it from its installer, and the copy in ~/.local/share can
        # only refresh itself from a copy of itself. The stamp records which
        # build the copy came from.
        made="$data/plasma/shells/org.kde.plasma.desktop/made-by-eidos"
        stamp="$data/eidos/lockscreen-from"
        if [ -e "$made" ] && [ "$(cat "$stamp" 2>/dev/null)" != "${pkgs.eidos}" ]; then
          bash "${pkgs.eidos}/share/eidos/scripts/install-lockscreen.sh" >/dev/null 2>&1 || exit 0
          printf '%s\n' "${pkgs.eidos}" > "$stamp"
        fi
      '';

      # The shell itself. It cannot be the plain ExecStart with a matching
      # Environment=, because systemd does not expand %h or $HOME there.
      startShell = pkgs.writeShellScript "eidos-start" ''
        export EIDOS_SHELL_PATH="''${XDG_DATA_HOME:-$HOME/.local/share}/eidos/shell"
        exec ${pkgs.eidos}/bin/eidos "$@"
      '';

      # NixOS runs nothing when an option is turned off, so everything the setup
      # above changed by hand has to be given back. Cheap enough to run at each
      # login: both halves stop before doing anything when there is nothing left
      # to undo.
      cleanup = pkgs.writeShellScript "eidos-cleanup" ''
        set -u
        data="''${XDG_DATA_HOME:-$HOME/.local/share}"

        if [ -e "$data/applications/eidos-key-launcher.desktop" ]; then
          ${python}/bin/python3 ${removeShortcuts}/bin/remove-shortcuts --remove
        fi

        saved="$(${kread} --file plasmarc --group OSD --key EidosSaved)"
        case "$saved" in
          "") ;;
          unset) ${kwrite} --file plasmarc --group OSD --key Enabled --delete ;;
          *) ${kwrite} --file plasmarc --group OSD --key Enabled "$saved" ;;
        esac
        [ -z "$saved" ] || ${kwrite} --file plasmarc --group OSD --key EidosSaved --delete
      '';
    in
    {
      options.mods.eidos.enable = lib.mkEnableOption "Eidos, a desktop shell for KDE Plasma 6";

      config = lib.mkMerge [
        (lib.mkIf cfg.enable {
          # Same unit upstream ships in scripts/install.sh, with the paths taken
          # from the package instead of the clone.
          systemd.user.services.eidos = {
            description = "Eidos shell";
            documentation = [ "https://github.com/Appaxaap/Eidos" ];

            # The shell draws on top of Plasma and needs the compositor, so it
            # starts with the workspace and stops with the session.
            after = [
              "plasma-core.target"
              "plasma-plasmashell.service"
            ];
            partOf = [ "graphical-session.target" ];
            wantedBy = [ "plasma-workspace.target" ];

            # Hand unused memory back to the system sooner instead of letting the
            # allocator keep it as arena slack.
            environment.MALLOC_CONF = "narenas:2,dirty_decay_ms:1000,muzzy_decay_ms:0,background_thread:true";

            # No PATH in this unit, neither from path nor from the default: it
            # would replace the user manager's, and systemd-run hands its own
            # environment to the app it starts, so desktop entries listed by
            # name (sonora, cc-switch) would fail to resolve and vanish without
            # a word. The wrapper puts kservice and the rest on PATH itself.
            enableDefaultPath = false;

            serviceConfig = {
              # Both are prefixed with "-": neither may keep the shell from
              # starting. The shortcuts are registered after the shell is up,
              # because retrying them can take a while.
              ExecStartPre = [ "-${startSetup}" ];
              ExecStartPost = [ "-${registerShortcuts}" ];

              ExecStart = "${startShell}";
              Restart = "on-failure";
              RestartSec = 1;
              # Anything Eidos started (terminals, apps) stays open when the
              # shell restarts, and its memory pressure is not a reason to stop
              # the shell.
              KillMode = "process";
              OOMPolicy = "continue";
            };
          };
        })

        # Eidos takes Win+Space, Win+N, Win+V, Win+. and Print away from Plasma
        # while it runs, and turns off KDE's own sound and brightness popups, so
        # switching it off has to give both back.
        (lib.mkIf (!cfg.enable && config.services.desktopManager.plasma6.enable) {
          systemd.user.services.eidos-cleanup = {
            description = "Put back what Eidos took from KDE";
            wantedBy = [ "plasma-workspace.target" ];
            serviceConfig = {
              Type = "oneshot";
              ExecStart = "${cleanup}";
            };
          };
        })
      ];
    };
}
