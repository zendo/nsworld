/*
  GNOME 的 font-hinting 默认是 slight，要手动对齐 hintnone：
  gsettings set org.gnome.desktop.interface font-antialiasing grayscale
  gsettings set org.gnome.desktop.interface font-hinting none
  gsettings set org.gnome.desktop.interface font-rendering manual
  不用 NixOS dconf 是因为值写进 ~/.config/dconf/user 后，
  删配置也清不掉；恢复默认用 dconf reset -f /org/gnome/desktop/interface/
*/
{
  flake.modules.nixos.clearstem =
    {
      pkgs,
      ...
    }:
    {
      # 库的补丁放在本模块内，只影响导入 clearstem 的机器。
      nixpkgs.overlays = [
        (final: prev: {
          # https://github.com/aurora-silicon/clearstem
          clearstemSrc = prev.fetchFromGitHub {
            owner = "aurora-silicon";
            repo = "clearstem";
            rev = "2a2b0ede01bf604bf1f52b1e17bbf67ff6c59269";
            hash = "sha256-DeFVKMCe2Sm6m3qb0InQBoNk7Eapipp6QvT84+658lc=";
          };

          # nixpkgs 的 freetype 已有上游 0001/0002，只补 0003 和 0004。
          freetype = prev.freetype.overrideAttrs (old: {
            patches = (old.patches or [ ]) ++ [
              "${final.clearstemSrc}/arch/freetype2-clearstem/0003-Enable-long-PCF-family-names.patch"
            ];
            postPatch = (old.postPatch or "") + ''
              patch -p2 -i ${final.clearstemSrc}/patches/freetype2/0004-clearstem-stem-darkening-and-gamma.patch
            '';
          });

          cairo = prev.cairo.overrideAttrs (old: {
            patches = (old.patches or [ ]) ++ [
              "${final.clearstemSrc}/patches/cairo/0001-clearstem-polarity-linear-glyph-gamma.patch"
            ];
          });

          gtk4 = prev.gtk4.overrideAttrs (old: {
            patches = (old.patches or [ ]) ++ [
              "${final.clearstemSrc}/patches/gtk4/0001-clearstem-gsk-polarity-text-gamma.patch"
            ];
          });
        })
      ];

      fonts.packages = with pkgs; [
        inter
        source-serif
        nerd-fonts.geist-mono
      ];

      environment.etc."fonts/conf.d/60-clearstem.conf".source =
        "${pkgs.clearstemSrc}/fontconfig/60-clearstem.conf";

      environment.sessionVariables = {
        FREETYPE_PROPERTIES = "cff:no-stem-darkening=0 type1:no-stem-darkening=0 t1cid:no-stem-darkening=0 autofitter:no-stem-darkening=0 cff:darkening-parameters=500,325,1000,250,1667,200,2333,0 autofitter:darkening-parameters=500,325,1000,250,1667,200,2333,0";
        CLEARSTEM_DARKEN = "1.0";
        CLEARSTEM_FT_GAMMA = "1.0";
        CLEARSTEM_CAIRO_GAMMA = "1.45,0.90";
        CLEARSTEM_GTK_GAMMA = "1.45,0.90";
        QML_DISABLE_DISTANCEFIELD = "1";
        QT_SCALE_FACTOR_ROUNDING_POLICY = "PassThrough";
      };

    };
}
