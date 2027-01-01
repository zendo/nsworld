{ inputs, ... }:
{
  flake.modules.hjem.links =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      linkDot = dir: "/home/${config.user}/nsworld/dotfiles/${dir}";
    in
    {
      files = {
        ".pi/agent/prompts".source = linkDot "agent/prompts";
        ".pi/agent/web-search.json".source = linkDot "agent/web-search.json";
      };

      # LC_ALL=C xdg-user-dirs-update --force
      # rm ~/.config/gtk-3.0/bookmarks ; xdg-user-dirs-gtk-update
      # "user-dirs.conf".text = "enabled=False";

      # ~/.config
      xdg.config.files = {
        # AutoStart
        # "autostart/helixnotes.desktop".source = "${pkgs.helixnotes}/share/applications/HelixNotes.desktop";

        "doom/config.org".source = linkDot "org/doom-emacs.org";
        "emacs/all-emacs.org".source = linkDot "org/all-emacs.org";

        "niri/config.kdl".source = linkDot "niri/config.kdl";
        "umbriel/config.toml".source = linkDot "umbriel/config.toml";
        "shojiwm/src/local.tsx".source = linkDot "shojiwm/local.tsx";

        "micro/settings.json" = {
          generator = lib.generators.toJSON { };
          value = {
            autosu = true;
            softwrap = true;
            hlsearch = true;
            saveundo = true;
            scrollbar = true;
            mkparents = true;
            diffgutter = true;
          };
        };

        # "ibus/rime/default.custom.yaml".source = linkDot "rime/default.custom.yaml";
        # "ibus/rime/rime_ice.custom.yaml".source = linkDot "rime/rime_ice.custom.yaml";
        "ibus/rime/ibus_rime.custom.yaml".text = ''
          patch:
            style:
              horizontal: true
        '';
      };

      # ~/.local/share
      xdg.data.files = {
        "fcitx5/rime/default.custom.yaml".source = linkDot "rime/default.custom.yaml";
        "fcitx5/rime/rime_ice.custom.yaml".source = linkDot "rime/rime_ice.custom.yaml";
      };
    };
}
