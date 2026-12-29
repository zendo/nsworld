{
  flake.modules.nixos.mods =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.programs.hacbox;
    in
    {
      options.programs.hacbox = {
        enable = lib.mkEnableOption "HacBox";
        package = lib.mkPackageOption pkgs "hacbox" { };
        autoStart = lib.mkEnableOption "starting HacBox via xdg-autostart";
        tunMode.enable = lib.mkEnableOption "the HacBox TUN/transparent proxy systemd service";
        user = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          example = "alice";
          description = "Desktop user whose HacBox data and core socket are managed by the service. Required with tunMode.";
        };
      };

      config = lib.mkMerge [
        {
          assertions = [
            {
              assertion = !cfg.tunMode.enable || (cfg.user != null && config.users.users.${cfg.user}.isNormalUser);
              message = "Set programs.hacbox.user to a normal NixOS user when enabling tunMode.";
            }
          ];
        }

        (lib.mkIf cfg.enable {
          environment.systemPackages = [
            cfg.package
            (lib.mkIf cfg.autoStart (
              pkgs.makeAutostartItem {
                name = "hacbox";
                package = cfg.package;
                prependExtraArgs = [ "--silent" ];
              }
            ))
          ];
        })

        (lib.mkIf (cfg.tunMode.enable && cfg.user != null) (
          let
            user = config.users.users.${cfg.user};
            dataDir = "${user.home}/.config/HacBox";
            core = "${cfg.package}/libexec/hacbox/resources/bin/hacbox-core";
            rulesets = "${cfg.package}/libexec/hacbox/resources/rulesets";
          in
          {
            # The root service writes into the desktop user's data directory.
            systemd.tmpfiles.rules = [
              "d ${dataDir} 0755 ${cfg.user} ${user.group} -"
            ];

            # Mirrors the unit HacBox installs itself: root core with the
            # capabilities needed for TUN and transparent proxy, while the
            # desktop app connects to it over /run/hacbox/core.sock.
            systemd.services.hacbox-core = {
              description = "HacBox Core Network Service";
              wantedBy = [ "multi-user.target" ];
              wants = [ "network-online.target" ];
              after = [
                "network-online.target"
                "systemd-resolved.service"
              ];
              environment.HACBOX_SYSTEMD_SERVICE = "1";
              serviceConfig = {
                Type = "simple";
                ExecStart = pkgs.writeShellScript "hacbox-core-service" ''
                  exec ${core} --service \
                    --data-dir ${lib.escapeShellArg dataDir} \
                    --ruleset-dir ${lib.escapeShellArg rulesets} \
                    --user-sid "$(${pkgs.coreutils}/bin/id -u -- ${lib.escapeShellArg cfg.user}):$(${pkgs.coreutils}/bin/id -g -- ${lib.escapeShellArg cfg.user})"
                '';
                Restart = "on-failure";
                RestartSec = "2s";
                RuntimeDirectory = "hacbox";
                RuntimeDirectoryMode = "0750";
                CapabilityBoundingSet = [
                  "CAP_NET_ADMIN"
                  "CAP_NET_RAW"
                  "CAP_SYS_PTRACE"
                  "CAP_DAC_READ_SEARCH"
                  "CAP_CHOWN"
                  "CAP_FOWNER"
                  "CAP_DAC_OVERRIDE"
                  "CAP_BPF"
                  "CAP_PERFMON"
                ];
                ProtectSystem = "strict";
                ReadWritePaths = [
                  "/run/hacbox"
                  dataDir
                  "-/etc/resolv.conf"
                ];
                PrivateTmp = true;
                LimitNOFILE = 65535;
                LimitMEMLOCK = "64M";
              };
            };
          }
        ))
      ];
    };
}
