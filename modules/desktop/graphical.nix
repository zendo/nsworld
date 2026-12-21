{
  flake.modules.nixos.graphical =
    {
      pkgs,
      config,
      lib,
      ...
    }:
    {
      # =====================================================
      # Locale
      # =====================================================
      i18n.defaultLocale = lib.mkDefault "zh_CN.UTF-8";

      # =====================================================
      # Network
      # =====================================================
      networking.networkmanager = {
        enable = true; # conflict with `networking.wireless`
        wifi.backend = "iwd"; # replace "wpa_supplicant"
      };

      # 长睡后 AP 可能已丢掉 PMKSA，iwd 带旧 PMKID 快速重连会被拒 (status=53)
      networking.wireless.iwd.settings.General.DisablePMKSA = true;

      # 不设国家码时 cfg80211 用 regdom 00(世界域),5GHz 全部标 NO-IR,
      # 只能被动扫描:开机首次找 AP 慢/怪。
      boot.extraModprobeConfig = ''
        options cfg80211 ieee80211_regdom=CN
      '';

      # =====================================================
      # Bluetooth
      # =====================================================
      hardware.bluetooth.enable = true;
      # services.blueman.enable = true;

      # =====================================================
      # Sound
      # =====================================================
      security.rtkit.enable = config.services.pipewire.enable;
      services.pipewire = {
        # jack.enable = true;
      };

      # =====================================================
      # Desktop Integration
      # =====================================================
      # FIXME: https://github.com/NixOS/nixpkgs/issues/149812
      environment.extraInit = ''
        export XDG_DATA_DIRS="$XDG_DATA_DIRS:${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}"
      '';

      # Make `xdg-open` works in FHS sandbox
      xdg.portal.xdgOpenUsePortal = true;

      # flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
      # flatpak install flathub io.github.kolunmi.Bazaar
      # services.flatpak.enable = true;

      # =====================================================
      # Security
      # =====================================================
      # setuid wrapper, 否则 pkexec 报 "pkexec must be setuid root"
      security.polkit.enablePkexecWrapper = true;

      # =====================================================
      # Input Devices
      # =====================================================
      services.keyd.enable = true;
      # services.kanata.enable = true;

      # =====================================================
      # Input Method
      # =====================================================
      mods.fcitx = {
        enable = true;
        # withWow = true;
        # withPinyin = true;
        withRime = true;
      };
      # or ibus
      # i18n.inputMethod = {
      #   enable = true;
      #   type = "ibus";
      #   ibus.engines = with pkgs.ibus-engines; [
      #     # libpinyin
      #     (rime.override {
      #       rimeDataPkgs = [
      #         pkgs.rime-ice
      #       ];
      #     })
      #   ];
      # };
    };
}
