/*
  Dynacat: 起始页 / 服务导航,配置在 assets/dynacat.yml。

  模块里不启用任何服务,host 侧一行:
      services'.dynacat.enable = true;
*/
{
  flake.modules.nixos.selfhosted =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.services'.dynacat;
    in
    {
      options.services'.dynacat.enable = lib.mkEnableOption "Dynacat dashboard server";

      config = lib.mkIf cfg.enable {
        systemd.services.dynacat = {
          description = "Dynacat dashboard server";
          wantedBy = [ "multi-user.target" ];
          wants = [ "network-online.target" ];
          after = [
            "network-online.target"
            "nss-user-lookup.target"
          ];
          environment = {
            DYNACAT_HOST = "127.0.0.1";
            DYNACAT_PORT = toString config.myVars.ports.dynacat;
          };
          serviceConfig = {
            ExecStart = "${lib.getExe pkgs.dynacat} --config /home/${config.myVars.user}/nsworld/modules/selfhosted/assets/dynacat.yml";
            Restart = "on-failure";
            WorkingDirectory = "/var/lib/dynacat";
            StateDirectory = "dynacat";
            CacheDirectory = "dynacat";
            # RuntimeDirectory = "dynacat";
          };
        };
      };
    };
}
