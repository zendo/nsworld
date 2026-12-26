{
  flake.modules.nixos.graphical =
    {
      pkgs,
      config,
      lib,
      ...
    }:
    let
      # tesseract looks for its data in one directory, named by TESSDATA_PREFIX,
      # and the tesseract Spectacle links has none at all (its OCR otherwise
      # complains on every start and reads nothing). Gathering the languages here
      # avoids building a second tesseract with them compiled in.
      tessdata = pkgs.runCommand "tessdata-eng-chi-jpn" { } ''
        mkdir -p $out
        ln -s ${pkgs.tesseract.languages.eng} $out/eng.traineddata
        ln -s ${pkgs.tesseract.languages.chi_sim} $out/chi_sim.traineddata
        # ln -s ${pkgs.tesseract.languages.chi_tra} $out/chi_tra.traineddata
        ln -s ${pkgs.tesseract.languages.jpn} $out/jpn.traineddata
      '';
    in
    {
      # =====================================================
      # Locale
      # =====================================================
      i18n.defaultLocale = lib.mkDefault "zh_CN.UTF-8";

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

      # environment.sessionVariables = {
      #   TESSDATA_PREFIX = tessdata;
      # };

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
