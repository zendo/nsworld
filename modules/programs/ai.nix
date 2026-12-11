{
  flake.modules.nixos.ai =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        nodejs
        # cc-switch
        cc-switch-bin

        # paseo
        # t3code

        # opencode
        # qwen-code
        # gemini-cli
        # claude-code
        # codex

        /*
          pi install npm:@keywaytech/pi-provider-manager
          pi install npm:@kkkiio/pi-web-ui
          pi install npm:pi-web-access
          pi install npm:pi-mcp-adapter
        */
        pi-coding-agent
        # omp

        # llm-agents.dsh
        # llm-agents.zcode
      ];

      # http://127.0.0.1:31415
      systemd.user.services.pi-ui = {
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
