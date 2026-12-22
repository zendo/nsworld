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

    };
}
