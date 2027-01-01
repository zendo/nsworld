{
  flake.modules.nixos.ssh = {
    services.openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        # 公网防扫描，连接限制和安全惩罚
        PerSourceNetBlockSize = "24:64";
        PerSourcePenalties = "authfail:10s invaliduser:1h noauth:30s grace-exceeded:30s";
      };
      hostKeys = [
        {
          path = "/var/lib/ssh/ssh_host_ed25519_key";
          type = "ed25519";
        }
      ];
    };
  };

  flake.modules.nixos.ssh-hosts =
    { lib, config, ... }:
    {
      programs.ssh.hosts = {
        # main
        yoga = {
          order = 100;
          hostname = config.myVars.ip.yoga;
        };

        # server
        svp = {
          order = 200;
          hostname = config.myVars.ip.svp;
          forwardAgent = true;
        };

        # qemu
        rmt = {
          order = 300;
          hostname = config.myVars.ip.rmt;
          forwardAgent = true;
        };

        vm-test = {
          order = 350;
          hostname = "127.0.0.1";
          port = 2222;
        };

        "github.com" = {
          hostname = "ssh.github.com";
          port = 443;
          order = 400;
        };

        "*" = {
          serverAliveInterval = 60;
          serverAliveCountMax = 5;
          order = 1000;
        };
      };
    };

  flake.modules.nixos.gpg = {
    programs.gnupg.agent = {
      enable = true;
    };
  };
}
