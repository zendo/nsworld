{
  flake.modules.nixos.programs =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.programs.flclash;
    in
    {
      options.programs.flclash = {
        enable = lib.mkEnableOption "FlClash";
        package = lib.mkPackageOption pkgs "flclash-bin" { };
        autoStart = lib.mkEnableOption "starting FlClash via xdg-autostart";
        tunMode = lib.mkEnableOption "the FlClash TUN mode helper";
        user = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          example = "alice";
          description = "Local desktop user allowed to use the TUN helper. Required with tunMode.";
        };
        group = lib.mkOption {
          type = lib.types.str;
          default = "users";
          example = "wheel";
          description = "Group under which the FlClash helper runs.";
        };
      };

      config = {
        assertions = [
          {
            assertion = !cfg.tunMode || (cfg.user != null && config.users.users.${cfg.user}.isNormalUser);
            message = "Set programs.flclash.user to a normal NixOS user when enabling tunMode.";
          }
        ];

        environment.systemPackages = lib.mkIf cfg.enable [
          cfg.package
          (lib.mkIf cfg.autoStart (
            pkgs.makeAutostartItem {
              name = "FlClash";
              package = cfg.package;
            }
          ))
        ];

        systemd.services.flclash-helper = lib.mkIf (cfg.tunMode && cfg.user != null) {
          description = "FlClash privileged core launcher for TUN mode";
          wantedBy = [ "multi-user.target" ];
          after = [
            "nftables.service"
            "iptables.service"
          ];
          startLimitIntervalSec = 60;
          startLimitBurst = 5;

          serviceConfig = {
            # NixOS can allocate user and group IDs at activation time.
            ExecStart = pkgs.writeShellScript "flclash-helper" ''
              export FLCLASH_HELPER_OWNER_UID="$(id -u -- ${lib.escapeShellArg cfg.user})"
              export FLCLASH_HELPER_OWNER_GID="$(id -g -- ${lib.escapeShellArg cfg.user})"
              exec ${cfg.package}/opt/FlClash/FlClashHelperService
            '';
            Group = cfg.group;
            RuntimeDirectory = "flclash";
            Restart = "on-failure";
            RestartSec = 5;
          };
        };
      };
    };
}
