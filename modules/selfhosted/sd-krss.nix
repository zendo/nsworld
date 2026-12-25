/*
  Krss: 自托管 RSS 阅读器(单二进制 + SQLite)。
    - 上游没有配置文件,全靠环境变量:KRSS_ADDR / KRSS_DATA_DIR / KRSS_STATIC_DIR;
    - KRSS_STATIC_DIR 由 pkgs.krss 的 wrapper 默认指到 $out/share/krss/static,这里不用写;
    - 数据库、插件、代理缓存全在 KRSS_DATA_DIR 下,所以只给它一个 StateDirectory。

  模块里不启用任何服务,host 侧一行:
      services'.krss.enable = true;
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
      cfg = config.services'.krss;
    in
    {
      options.services'.krss = {
        enable = lib.mkEnableOption "Krss RSS reader";
      };

      config = lib.mkIf cfg.enable {
        systemd.services.krss = {
          description = "Krss RSS reader";
          after = [ "network.target" ];
          wants = [ "network.target" ];
          wantedBy = [ "multi-user.target" ];

          environment = {
            KRSS_ADDR = "127.0.0.1:${toString config.myVars.ports.krss}";
            KRSS_DATA_DIR = "/var/lib/krss";
            KRSS_LOG_LEVEL = "info";
          };

          serviceConfig = {
            ExecStart = lib.getExe pkgs.krss;
            # 外部插件是从 plugins/<id>/ 里 exec 出来的,目录必须可写可执行
            StateDirectory = "krss";
            StateDirectoryMode = "0700";
            WorkingDirectory = "/var/lib/krss";
            DynamicUser = true;
            Restart = "on-failure";
          };
        };
      };
    };
}
