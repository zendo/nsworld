/*
  Fusion: 轻量自托管 RSS 阅读器。

  模块里不启用任何服务,host 侧一行:
      services'.fusion.enable = true;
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
      cfg = config.services'.fusion;
    in
    {
      options.services'.fusion.enable = lib.mkEnableOption "Fusion RSS reader";

      config = lib.mkIf cfg.enable {
        systemd.services.fusion = {
          after = [ "network.target" ];
          wants = [ "network.target" ];
          # https://github.com/0x2E/fusion/blob/master/.env.example
          # 注意: fusion 1.3.2 还不支持指定监听地址(FUSION_HOST 只在 master 有),
          # 固定 :PORT 监听 0.0.0.0;外部进不来是因为防火墙没开 4204,访问只走 Caddy
          environment = {
            FUSION_PORT = toString config.myVars.ports.fusion;
            FUSION_DB_PATH = "/var/lib/fusion/fusion.db";
            # 登录密码;想让浏览器/客户端登录,就不要开 ALLOW_EMPTY_PASSWORD。
            # 想不进 nix store 就改成 environmentFile = /run/secrets/fusion.env
            FUSION_PASSWORD = "123";
            # 反代在本机,让登录限流 / 日志看到真实客户端 IP 而不是 127.0.0.1
            FUSION_TRUSTED_PROXIES = "127.0.0.1";
            # 默认 false 会拒掉 127.0.0.1 / 内网地址的源(SSRF 防护),
            # 内网自建的源(本机 RSSHub 之类)不加这个根本订阅不上
            FUSION_ALLOW_PRIVATE_FEEDS = "true";
          };
          serviceConfig = {
            StateDirectory = "fusion";
            StateDirectoryMode = "0700";
            ExecStart = "${lib.getExe pkgs.fusion}";
            Restart = "on-failure";
            DynamicUser = true;
          };
          wantedBy = [ "multi-user.target" ];
        };
      };
    };
}
