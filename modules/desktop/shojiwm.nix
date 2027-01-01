{ inputs, config, ... }:
let
  fm = config.flake.modules;
in
{
  # ╭──────────────────────────────────────────╮
  # │ Shojiwm                                  │
  # ╰──────────────────────────────────────────╯
  flake.modules.nixos.shojiwm =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      imports = [
        inputs.shojiwm.nixosModules.default
        fm.nixos.wm
      ];
      programs.shojiwm = {
        enable = true;
        initConfig = {
          enable = true;
          users = [ "${config.myVars.user}" ];
        };
      };
      environment.systemPackages = with pkgs; [
        # 默认配置从 PATH 里启动 shoji-bar-4。
        inputs.shoji-bar.packages.${pkgs.stdenv.hostPlatform.system}.default
        shotori
        cliphist
      ];

      # ShojiWM 实现 wlr-gamma-control，gammastep 走 Wayland 后端调色温。
      services.gammastep = {
        enable = true;
        temperature.night = 3500;
        extraOptions = [
          "-m"
          "wayland"
        ];
      };

      # Chrome 等应用通过 libsecret / Secret portal 访问系统密钥环。
      services.gnome.gnome-keyring.enable = true;
      # 保持现有的 OpenSSH ssh-agent（会预加载 key），不用 gcr 的 ssh-agent。
      # services.gnome.gcr-ssh-agent.enable = lib.mkForce false;
      xdg.portal.config.shojiwm."org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];

      # geoclue 2.8 的 IP source 需要显式 method，nixpkgs 模块尚未写入。
      # NM 用 iwd，而 geoclue 的 WiFi source 只支持 wpa_supplicant，只能靠 IP。
      environment.etc."geoclue/conf.d/10-ip.conf".text = ''
        [ip]
        enable=true
        method=ichnaea
      '';
      systemd.services.geoclue.restartTriggers = [
        config.environment.etc."geoclue/conf.d/10-ip.conf".source
      ];

      # niri 的 systemd 会话单元带 Wants=xdg-desktop-autostart.target；
      # ShojiWM 没有会话单元，等它发布 Wayland socket 后再拉起自动启动项。
      services.xserver.desktopManager.runXdgAutostartIfNone = lib.mkDefault true;
      systemd.user.services.shojiwm-xdg-autostart = {
        description = "Start XDG autostart applications for ShojiWM";
        wantedBy = [ "graphical-session.target" ];
        bindsTo = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = pkgs.writeShellScript "shojiwm-xdg-autostart" ''
            set -eu
            systemctl=${config.systemd.package}/bin/systemctl
            for _ in $(seq 1 300); do
              display=$("$systemctl" --user show-environment | sed -n 's/^WAYLAND_DISPLAY=//p')
              if [ -n "$display" ] && [ -S "$XDG_RUNTIME_DIR/$display" ]; then
                exec "$systemctl" --user start xdg-autostart-if-no-desktop-manager.target
              fi
              sleep 0.1
            done
            echo "timed out waiting for ShojiWM Wayland socket" >&2
            exit 1
          '';
        };
      };
    };
}
