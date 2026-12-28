{ config, ... }:
{
  flake.modules.nixos.workstation = {
    imports = with config.flake.modules.nixos; [
      myvars
      # secrets

      mods
      services
      selfhosted

      # [ core ]
      base
      boot
      fonts
      ssh
      ssh-hosts
      # gpg
      user

      # [ desktop ]

      # [ networking ]
      dns
      # avahi
      firewall
      networkmanager
      # samba
      # tailscale

      # [ nix ]
      # nix-cache
      nix-tools
      nixconfig
      nixpkgs

      # [ programs ]
      cli
      git
      gui
      chrome
      firefox

      # [ services ]
      # kanata
      # keyd
      xremap

      # [ profiles ]

      # [ shell ]
      alias
      bash
      # fish
      # zsh
      terminal

      # [ virt ]

      # [ xdg ]
      data-center
      env
      mime
    ];
  };
}
