{
  flake.modules.nixos.env = {
    environment.localBinInPath = true; # ~/.local/bin
    environment.sessionVariables = {
      # EDITOR = "emacsclient -c -a emacs";
      EDITOR = "fresh";
      VISUAL = "fresh";
      # PAGER = "moor";
      TERMINAL = "ghostty";
      NIXOS_OZONE_WL = 1; # Electron wayland native
      _JAVA_OPTIONS = "-Dsun.java2d.uiScale=2";
    };
  };

  flake.modules.nixos.graphical =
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
        # ln -s ${pkgs.tesseract.languages.chi_tra} $out/chi_tra.traineddata
        ln -s ${pkgs.tesseract.languages.jpn} $out/jpn.traineddata
      '';
    in
    {
      environment.sessionVariables = {
        TESSDATA_PREFIX = tessdata;
      };
    };
}
