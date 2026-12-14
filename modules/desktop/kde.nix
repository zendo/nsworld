/*
  kscreen-doctor -o
  sa
*/
{
  flake.modules.nixos.kde =
    { pkgs, ... }:
    let
      # tesseract looks for its data in one directory, named by TESSDATA_PREFIX,
      # and the tesseract Spectacle links has none at all (its OCR otherwise
      # complains on every start and reads nothing). Gathering the languages here
      # avoids building a second tesseract with them compiled in.
      tessdata = pkgs.runCommand "tessdata-eng-chi-jpn" { } ''
        mkdir -p $out
        ln -s ${pkgs.tesseract.languages.eng} $out/eng.traineddata
        ln -s ${pkgs.tesseract.languages.chi_sim} $out/chi_sim.traineddata
        ln -s ${pkgs.tesseract.languages.chi_tra} $out/chi_tra.traineddata
        ln -s ${pkgs.tesseract.languages.jpn} $out/jpn.traineddata
      '';
    in
    {
      services.desktopManager.plasma6.enable = true;
      services.displayManager.plasma-login-manager.enable = true;

      programs.kde-pim.enable = false;
      services.colord.enable = true;
      programs.kdeconnect.enable = true;
      programs.partition-manager.enable = true;

      mods.eidos.enable = true;

      # pam_env sets this at login, so the whole session gets it: Quickshell, the
      # Spectacle it starts for screenshots, and any other tesseract reader.
      environment.sessionVariables.TESSDATA_PREFIX = tessdata;

      environment.systemPackages =
        with pkgs;
        [
          kde-backup
          # [ plasma widgets ]
          kurve
          plasmusic-toolbar
          plasma-gnome-pager
        ]
        ++ (with kdePackages; [
          kdialog
          # yakuake
          kclock
          krfb
          krdc
          kwave
          ksystemlog
          kcolorchooser
          karousel # Scrollable tiling wm
          # kleopatra
          # korganizer
        ]);

      environment.plasma6.excludePackages = with pkgs.kdePackages; [
        elisa
        khelpcenter
        discover
        # print-manager
        plasma-browser-integration
      ];
    };
}
