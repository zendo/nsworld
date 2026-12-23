/*
  Comigo: 漫画下载器 + Web 界面。

  模块里不启用任何服务,host 侧一行:
      services'.comigo.enable = true;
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
      cfg = config.services'.comigo;
    in
    {
      options.services'.comigo.enable = lib.mkEnableOption "Comigo comic downloader";

      # https://comigo.xyz/manual/deployment#enviroment-variables
      # 注意: comigo 不支持指定监听地址，固定 0.0.0.0
      config = lib.mkIf cfg.enable {
        systemd.services.comigo = {
          after = [ "network.target" ];
          wants = [ "network.target" ];
          environment = {
            HOME = "%S/comigo";
            COMIGO_PORT = toString config.myVars.ports.comigo;
            COMIGO_ENABLE_UPLOAD = "true";
          };
          serviceConfig = {
            StateDirectory = "comigo";
            StateDirectoryMode = "0700";
            ExecStart = "${lib.getExe pkgs.comigo} run --no-tui --no-default-library";
            Restart = "on-failure";
            DynamicUser = true;
          };
          wantedBy = [ "multi-user.target" ];
        };
      };
    };
}
