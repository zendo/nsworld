{
  flake.modules.nixos.programs =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.programs.oh-my-posh;

      jsonFormat = pkgs.formats.json { };

      settingsFile = jsonFormat.generate "oh-my-posh.json" cfg.settings;

      configArgument =
        if cfg.settings != { } then
          "--config /etc/oh-my-posh/config.json"
        else if cfg.useTheme != null then
          "--config ${cfg.package}/share/oh-my-posh/themes/${cfg.useTheme}.omp.json"
        else if cfg.configFile != null then
          "--config ${toString cfg.configFile}"
        else
          "";
    in
    {
      options.programs.oh-my-posh = {
        enable = lib.mkEnableOption "oh-my-posh, a prompt theme engine for any shell";

        package = lib.mkPackageOption pkgs "oh-my-posh" { };

        enableBashIntegration = lib.mkEnableOption "Bash integration" // {
          default = true;
        };
        enableFishIntegration = lib.mkEnableOption "Fish integration" // {
          default = true;
        };
        enableZshIntegration = lib.mkEnableOption "Zsh integration" // {
          default = true;
        };

        settings = lib.mkOption {
          inherit (jsonFormat) type;
          default = { };
          description = ''
            Configuration written to {file}`/etc/oh-my-posh/config.json`.
            See <https://ohmyposh.dev/docs/configuration/general>.
          '';
        };

        useTheme = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          example = "pure";
          description = ''
            Use one of the official themes. This should be a name from this list:
            <https://ohmyposh.dev/docs/themes>.
          '';
        };

        configFile = lib.mkOption {
          type = with lib.types; nullOr (either path str);
          default = null;
          description = ''
            Path to a custom configuration path, can be json, yaml or toml.
          '';
        };
      };

      config = lib.mkIf cfg.enable {
        assertions = [
          {
            assertion =
              lib.count (x: x) [
                (cfg.settings != { })
                (cfg.useTheme != null)
                (cfg.configFile != null)
              ] <= 1;
            message = "oh-my-posh: Only one of 'settings', 'useTheme', or 'configFile' can be configured at a time.";
          }
        ];

        environment.systemPackages = [ cfg.package ];

        environment.etc = lib.mkIf (cfg.settings != { }) {
          "oh-my-posh/config.json".source = settingsFile;
        };

        programs.bash.promptInit = lib.mkIf cfg.enableBashIntegration ''
          eval "$(${lib.getExe cfg.package} init bash ${configArgument})"
        '';

        programs.zsh.promptInit = lib.mkIf cfg.enableZshIntegration ''
          eval "$(${lib.getExe cfg.package} init zsh ${configArgument})"
        '';

        programs.fish.interactiveShellInit = lib.mkIf cfg.enableFishIntegration ''
          ${lib.getExe cfg.package} init fish ${configArgument} | source
        '';
      };
    };
}
