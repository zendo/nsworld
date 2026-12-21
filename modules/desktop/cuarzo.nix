{
  flake.modules.nixos.cuarzo =
    {
      lib,
      pkgs,
      ...
    }:
    {
      # Cuarzo 没有自带 greeter，用轻量的 ly 选择 cuarzo.desktop 会话。
      services.displayManager.ly.enable = true;
      services.displayManager.defaultSession = lib.mkDefault "cuarzo";
      services.displayManager.sessionPackages = [ pkgs.cuarzo ];
      services.graphical-desktop.enable = true;

      environment.systemPackages = with pkgs; [
        cuarzo
        gammastep
        ffmpegthumbnailer
      ];

      # 用户级 cuarzo-session.target / cz-*.service、D-Bus portal 激活。
      systemd.packages = [ pkgs.cuarzo ];
      services.dbus.packages = [ pkgs.cuarzo ];

      fonts.packages = [ pkgs.cuarzo ];

      security.pam.services.cz-doorman = { };

      xdg.portal = {
        enable = true;
        extraPortals = with pkgs; [
          cuarzo
          xdg-desktop-portal-gtk
        ];
        configPackages = lib.mkDefault [ pkgs.cuarzo ];
      };

      # Crystals / Settings / Services 通过 D-Bus 询问这些系统服务。
      security.polkit.enable = true;
      security.rtkit.enable = lib.mkDefault true;
      services.pipewire.enable = lib.mkDefault true;
      services.upower.enable = lib.mkDefault true;
      services.geoclue2.enable = lib.mkDefault true;
      services.accounts-daemon.enable = true;
      networking.networkmanager.enable = lib.mkDefault true;
      hardware.bluetooth.enable = lib.mkDefault true;
      services.libinput.enable = lib.mkDefault true;
    };
}
