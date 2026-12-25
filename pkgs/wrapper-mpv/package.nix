{ pkgs, nix-wrapper-modules, ... }:

nix-wrapper-modules.wrappers.mpv.wrap {
  inherit pkgs;
  package = (
    pkgs.mpv.override {
      youtubeSupport = false; # :yt-dlp
      scripts = with pkgs.mpvScripts; [
        mpris
        # uosc
        inhibit-gnome
        thumbfast
        modernz
      ];
    }
  );
  "mpv.conf".content = ''
    # 预设一套高质量渲染设置，性能不够时注释
    profile=gpu-hq

    # hwdec=vulkan 要求 vo=gpu-next；AMD 上 auto-safe 走 vaapi，兼容编码更多
    vo=gpu-next
    hwdec=auto-safe

    keep-open=yes
    force-window=yes
    save-position-on-quit=yes
    autocreate-playlist=filter
    sub-auto=fuzzy

    # 快进时左上角显示进度消息
    osd-on-seek=msg
    screenshot-directory=~/Pictures
    screenshot-format=png
  '';
  "mpv.input".content = ''
    UP   add volume 2
    DOWN add volume -2
    Shift+UP   seek 60
    Shift+DOWN seek -60

    h     cycle fullscreen
    ENTER cycle fullscreen
    ESC   set fullscreen no
    q     quit
  '';
}
