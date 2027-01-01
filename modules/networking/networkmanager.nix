{
  flake.modules.nixos.networkmanager = {

    networking.networkmanager = {
      enable = true; # conflict with `networking.wireless`
      wifi.backend = "iwd"; # replace "wpa_supplicant"
    };

    # 长睡后 AP 可能已丢掉 PMKSA，iwd 带旧 PMKID 快速重连会被拒 (status=53)
    # networking.wireless.iwd.settings.General.DisablePMKSA = true;
    #
    # # 不设国家码时 cfg80211 用 regdom 00(世界域),5GHz 全部标 NO-IR,
    # # 只能被动扫描:开机首次找 AP 慢/怪。
    # boot.extraModprobeConfig = ''
    #   options cfg80211 ieee80211_regdom=CN
    # '';

  };
}
