# https://sw.kovidgoyal.net/kitty/conf
# https://sw.kovidgoyal.net/kitty/_downloads/433dadebd0bf504f8b008985378086ce/kitty.conf
{ inputs, ... }:
{
  perSystem =
    { pkgs, ... }:
    {
      packages.wrapper-kitty = inputs.omniflake.flakes.nix-wrapper-modules.wrappers.kitty.wrap {
        inherit pkgs;
        # Tomorrow_Night/Stranger_Theme_Tigers/Ghostty_Default
        # Afterglow/vague/bl1nk
        themeFile = "Ghostty_Default";
        settings = {
          # Ghostty_Default 的背景 #292c33 偏灰，压成深黑
          background = "#0f0f0f";
          selection_foreground = "#0f0f0f";
          # shell = "zsh -l";
          # MAYBE
          # show right prompts
          # shell_integration = "no-cursor no-sudo";
          background_opacity = "0.9";
          wayland_titlebar_color = "background";
          hide_window_decorations = "yes";
          # Fonts: JetBrains Mono / Maple Mono
          # 用 NL-NF-CN 变体（无连字 / Nerd 图标 / 含 CJK）
          font_family = "Maple Mono NL NF CN";
          font_size = "11";
          # 禁用连字
          disable_ligatures = "always";
          font_features = "JetBrains Mono -liga";
          # Window
          initial_window_width = 800;
          initial_window_height = 600;
          window_padding_width = 5;
          remember_window_size = "no";
          confirm_os_window_close = "0";
          # Tab
          tab_bar_edge = "top";
          tab_bar_style = "powerline";
          tab_powerline_style = "round";
          # Cursor
          cursor_shape = "block";
          cursor_trail = 3;
          # Scrollback
          scrollback_lines = 3000;
          # Bell
          enable_audio_bell = "no";
          # visual_bell_color = "red";
          # window_alert_on_bell = "yes";
          # bell_on_tab = "🔔 ";
        };
        keybindings = {
          "f11" = "toggle_fullscreen";
          "alt+w" = "copy_to_clipboard";
          "ctrl+y" = "paste_from_clipboard";
          "alt+v" = "scroll_page_up";
          "ctrl+shift+v" = "scroll_page_down";
          "ctrl+shift+backspace" = "close_window";
          # "ctrl+z>2" = "new_window";
          # "ctrl+z>x" = "swap_with_window";
        };
      };
    };
}
