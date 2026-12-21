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
        # opencode
        # opencode-desktop-bin
        pi-gui

        freebuff
        free-pi-cli

        # llm-agents.dsh
        # llm-agents.zcode
      ];

      # http://127.0.0.1:31415
      systemd.user.services.pi-ui = {
        # enable = false;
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

      # app.paseo.sh http://127.0.0.1:6767
      systemd.user.services.paseo = {
        enable = false;
        description = "paseo daemon";
        wantedBy = [ "default.target" ];
        # Providers (claude/codex/...) and workspace scripts are spawned as
        # children of this unit; same minimal-PATH problem as pi-ui, they need
        # the system profile to find bash and their CLI binaries.
        path = [
          "/run/current-system/sw"
          pkgs.bash
        ];
        environment = {
          PASEO_WEB_UI_ENABLED = "true";
        };
        serviceConfig = {
          ExecStart = "${pkgs.paseo}/bin/paseo daemon run";
          Restart = "on-failure";
          RestartSec = 2;
          KillMode = "mixed";
          TimeoutStopSec = 30;
        };
      };

      # http://127.0.0.1:3773
      systemd.user.services.t3code = {
        enable = false;
        description = "t3code server";
        wantedBy = [ "default.target" ];
        path = [
          "/run/current-system/sw"
          pkgs.bash
        ];
        serviceConfig = {
          ExecStart = "${pkgs.t3code-bin}/bin/t3 serve --no-browser";
          Restart = "on-failure";
          RestartSec = 2;
          KillMode = "mixed";
          TimeoutStopSec = 30;
        };
      };

    };
}
