{
  flake.modules.nixos.ai =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        nodejs
        # cc-switch
        cc-switch-bin

        pi-coding-agent
        # omp
        # opencode-desktop

        freebuff
        free-pi-cli

        # llm-agents.dsh
        # llm-agents.zcode
      ];

      # http://127.0.0.1:8787/?token=XXZ05TT5uk_CyHWFQVgSMjlZqLXoY0KY
      systemd.user.services.seed-pi-web = {
        # enable = false;
        description = "seed-pi-web";
        wantedBy = [ "default.target" ];
        path = [ "/run/current-system/sw" ];
        environment = {
          HOST = "127.0.0.1";
          PORT = "8787";
          SEED_PI_WEB_PI_BIN = "${pkgs.pi-coding-agent}/bin/pi";
          SEED_PI_WEB_SHELL = "${pkgs.bash}/bin/bash";
          SEED_PI_WEB_TOKEN = "XXZ05TT5uk_CyHWFQVgSMjlZqLXoY0KY";
        };
        serviceConfig = {
          ExecStart = "${pkgs.seed-pi-web}/bin/seed-pi-web start -f";
          Restart = "on-failure";
          RestartSec = 2;
        };
      };

      # http://127.0.0.1:30141
      systemd.user.services.pi-web = {
        description = "Pi Web UI for the pi coding agent";
        wantedBy = [ "default.target" ];
        # The user manager has no system profile in PATH; pi's bash tool runs
        # commands from this service and needs a shell to resolve them.
        path = [
          "/run/current-system/sw"
          pkgs.bash
        ];
        environment = {
          PI_WEB_NO_OPEN = "1";
          PI_WEB_HOSTNAME = "127.0.0.1";
          PI_WEB_SKIP_VERSION_CHECK = "1";
        };
        serviceConfig = {
          ExecStart = "${pkgs.pi-web}/bin/pi-web --no-open -p 30141";
          Restart = "on-failure";
          RestartSec = 2;
        };
      };

      systemd.user.services.pi-ui = {
        enable = false;
        description = "pi-ui";
        wantedBy = [ "default.target" ];
        # Systemd user services get a minimal PATH (coreutils, grep, ...) with no
        # shell and no system profile. pi spawns every bash tool command as a
        # child of this service, so without the profile it cannot resolve
        # `bash`/`sh` and the tool fails with "Executable not found in $PATH".
        path = [
          "/run/current-system/sw"
          pkgs.bash
        ];
        serviceConfig = {
          ExecStart = "${pkgs.pi-ui}/bin/pi-ui";
          Restart = "on-failure";
          RestartSec = 2;
        };
      };

    };
}
