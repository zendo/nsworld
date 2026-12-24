{ inputs, config, ... }:
let
  fm = config.flake.modules;
in
{
  flake.modules.nixos.wm =
    { pkgs, ... }:
    {
      imports = [
        # fm.nixos.dux
        # fm.nixos.noctalia
        fm.nixos.mandara
        # fm.nixos.greetd
        # fm.nixos.ly
      ];

      security = {
        soteria.enable = true; # Polkit agent
        pam.services.hyprlock = { };
      };

      services'.shikane.enable = true;
      services'.vicinae.enable = true;

      services = {
        gvfs.enable = true; # (webkitgtk)
        upower.enable = true;
        geoclue2.enable = true;
        tumbler.enable = true; # thumbnailer service
      };

      programs.thunar = {
        enable = true;
        plugins = with pkgs; [
          thunar-archive-plugin
          thunar-volman
        ];
      };

      environment.pathsToLink = [
        "/share"
        "/share/fcitx5" # for fxitx theme
      ];

      environment.sessionVariables = {
        # GDK_BACKEND = "wayland";
        # WLR_DRM_NO_ATOMIC = "1";
        WLR_NO_HARDWARE_CURSORS = "1";
      };

      environment.systemPackages = with pkgs; [
        libnotify # notify-send
        wlogout
        hyprlock
        wf-recorder
        uwsm
        xwayland-satellite
        wev # wayland event view
        # waypipe # proxy ?
        # wtype # xdotool
        nirimod
        luciole

        # Display
        avizo # lightctl / volumectl
        brightnessctl
        wlsunset
        wl-gammactl
        wlr-randr
        wdisplays

        # Media
        # grim # grab image
        # slurp # select region
        nomacs
        # pavucontrol
        pwvucontrol # Pipewire Volume Control
        playerctl # media player control
        pamixer # volume control

        # Needs when use other DM
        adwaita-icon-theme
        gnome-themes-extra
        glib.dev # gsettings
        dconf-editor

        loupe
        papers
        # file-roller
        xarchiver
        # gnome.gnome-power-manager
        # gnome.gnome-characters
        # gthumb
        # kdePackages.gwenview
        gparted
      ];
    };

  # ╭──────────────────────────────────────────╮
  # │ NIRI                                     │
  # ╰──────────────────────────────────────────╯
  flake.modules.nixos.niri = {
    imports = [ fm.nixos.wm ];
    programs.niri.enable = true;
    services.displayManager.dux-greeter.compositor.name = "niri";
  };

  # ╭──────────────────────────────────────────╮
  # │ Umbriel                                  │
  # ╰──────────────────────────────────────────╯
  flake.modules.nixos.umbriel = {
    imports = [ fm.nixos.wm ];
    programs.umbriel.enable = true;
  };

  # ╭──────────────────────────────────────────╮
  # │ Mandara                                  │
  # ╰──────────────────────────────────────────╯
  flake.modules.nixos.mandara =
    {
      config,
      lib,
      ...
    }:
    {
      imports = [ inputs.mandara.nixosModules.default ];
      programs.mandara.enable = true;
      programs.mandara.greeter.enable = true; # Mandara Login

      # 对应 HM 的 programs.mandara.systemd.enable，niri 会拉起 graphical-session.target
      systemd.user.services.mandara = {
        description = "Mandara Shell";
        documentation = [ "https://github.com/theHamdiz/mandara" ];
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        wantedBy = [ "graphical-session.target" ];
        unitConfig.ConditionEnvironment = "WAYLAND_DISPLAY";
        serviceConfig = {
          ExecStart = lib.getExe config.programs.mandara.package;
          Restart = "on-failure";
          KillMode = "mixed";
        };
      };
    };

  # ╭──────────────────────────────────────────╮
  # │ GREETD                                   │
  # ╰──────────────────────────────────────────╯
  flake.modules.nixos.greetd =
    {
      lib,
      pkgs,
      config,
      ...
    }:
    {
      services.greetd = {
        enable = true;
        useTextGreeter = true;
        settings = {
          default_session = {
            command = ''
              ${lib.getExe pkgs.tuigreet} \
              --sessions ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions \
              --time \
              --time-format '%Y-%m-%d %H:%M' \
              --asterisks \
              --remember \
              --remember-session
            '';
          };
        };
      };
    };

  # ╭──────────────────────────────────────────╮
  # │ LY                                       │
  # ╰──────────────────────────────────────────╯
  flake.modules.nixos.ly = {
    services.displayManager.ly = {
      enable = true;
      # https://codeberg.org/fairyglade/ly/src/branch/master/res/config.ini
      settings = {
        animation = "matrix";
        bigclock = true;
        session_log = null;
        clear_password = true;
        hide_version_string = true;
      };
    };
  };

  # ╭──────────────────────────────────────────╮
  # │ DMS                                      │
  # ╰──────────────────────────────────────────╯
  flake.modules.nixos.dux = {
    programs.dux-shell = {
      enable = true;
    };

    # include fonts:
    # https://github.com/NixOS/nixpkgs/blob/master/nixos/modules/services/display-managers/dux-greeter.nix#L300
    services.displayManager.dux-greeter = {
      # enable = true;
    };

    # programs.dsearch.enable = true;
  };

  # ╭──────────────────────────────────────────╮
  # │ Noctalia                                 │
  # ╰──────────────────────────────────────────╯
  flake.modules.nixos.noctalia = {
    programs.noctalia = {
      enable = true;
      systemd.enable = true;
    };

    services.displayManager.noctalia-greeter = {
      enable = true;
    };
  };
}
