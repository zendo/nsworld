{ inputs, config, ... }:
let
  userName = "zendo";
  hostName = "svp";
  fm = config.flake.modules;
in
{
  # nixos-rebuild --target-host root@svp --flake .#svp boot --install-bootloader
  # colmena apply --no-substitutes --on svp && ssh zendo@svp dix last
  flake.nixosConfigurations.svp = inputs.nixpkgs.lib.nixosSystem {
    modules = with fm.nixos; [
      host-svp
      host-svp-disko-btrfs

      myvars
      # secrets
      mods
      services
      selfhosted

      # [ profiles ]
      # gpu-intel
      server

      # [ core ]
      base
      boot
      ssh
      ssh-hosts
      # gpg
      user

      # [ networking ]
      dns
      avahi
      firewall
      samba
      # tailscale

      # [ nix ]
      # nix-cache
      # nix-tools
      nixconfig
      nixpkgs

      # [ shell ]
      alias
      bash
      # fish
      # zsh
      # terminal

      # [ virt ]
      docker

      # [ xdg ]
      data-center
      # mime
    ];
  };

  flake.modules.nixos.host-svp =
    { config, pkgs, ... }:
    {
      myVars.user = userName;
      networking.hostName = hostName;

      # `mkpasswd`
      users.users.${userName}.initialHashedPassword =
        "$y$j9T$aNhZV153pAbvGMeFqjGmn.$iH18jxovF5Huof8U4NNPK/EVWHH75o5x8lRzq8IHZO3";

      environment.systemPackages = with pkgs; [
        impala # tui wifi for iwd
        brightnessctl # brightnessctl set 50%
      ];

      # [ selfhosted ]
      services.caddy.enable = true;
      # services.homepage-dashboard.enable = true;
      services.navidrome.enable = true;
      # services.dufs.enable = true;
      services.goshs.enable = true;
      # services.miniflux.enable = true; # wall
      services.memos.enable = true;
      services.aria2.enable = true;
      services.rqbit.enable = true;
      # services.suwayomi-server.enable = true;
      services'.comigo.enable = true;
      services'.krss.enable = true;
      services'.dynacat.enable = true;
      # services.syncthing.enable = true;
      services.scrutiny.enable = true;
      # services.immich.enable = true;
      # services.vaultwarden.enable = true;
      services.beszel = {
        hub.enable = true;
        agent.enable = true;
        agent.environment = {
          KEY = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKRs2TkpwEXDkq96tZ7uflRsQHu1OgZb8fL/vxxu+kRY";
        };
      };

      # [ firewall ]
      # BT 对等端口必须对外,反代救不了。端口直接取服务选项,不和 ports.nix / 服务配置漂移。
      networking.firewall = {
        allowedTCPPorts = [ config.services.rqbit.peerPort ];
        allowedUDPPorts = [ config.services.rqbit.peerPort ];
        allowedTCPPortRanges = config.services.aria2.settings.listen-port;
        allowedUDPPortRanges = config.services.aria2.settings.listen-port;
      };

      # iwctl -> station wlan0 connect SSID
      networking.wireless.iwd.enable = true;

      services.logind.settings.Login = {
        HandleLidSwitch = "ignore";
        HandleLidSwitchExternalPower = "ignore";
      };

      # Blank the console after 10 minutes of inactivity.
      boot.kernelParams = [ "consoleblank=600" ];
      boot.loader = {
        efi.efiSysMountPoint = "/efi";
        systemd-boot = {
          enable = true;
          configurationLimit = 5;
        };
      };

      # 内核/initrd 更新只有重启才生效。
      systemd = {
        services.scheduled-reboot = {
          description = "Scheduled reboot";
          serviceConfig = {
            Type = "oneshot";
            ExecStart = "${config.systemd.package}/bin/systemctl reboot";
          };
        };
        timers.scheduled-reboot = {
          wantedBy = [ "timers.target" ];
          timerConfig = {
            OnCalendar = "Sun 04:00";
            Persistent = true;
          };
        };
      };

      zramSwap.enable = true;
      swapDevices = [
        {
          device = "/var/swapfile";
          size = 1024 * 8;
        }
      ];

    };
}
