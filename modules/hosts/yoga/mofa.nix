{
  flake.modules.nixos.host-yoga =
    {
      pkgs,
      config,
      lib,
      ...
    }:
    {
      environment.systemPackages = with pkgs; [
        bowel
        # (makeAutostartItem {
        #   name = "bowel";
        #   package = bowel;
        #   prependExtraArgs = [ "--mygo-opened-at-login" ];
        # })
        mihomo
        sing-box
        zashboard
        # gui-for-singbox
        # gui-for-clash
      ];

      # programs.flclash = {
      #   enable = true;
      #   tunMode = true;
      #   user = config.myVars.user;
      #   autoStart = true;
      # };

      # programs.throne = {
      #   enable = true;
      #   tunMode.enable = true;
      # };

      programs.hacbox = {
        enable = true;
        autoStart = true;
        tunMode.enable = true;
        user = config.myVars.user;
      };

      services.sing-box = {
        # enable = true;
        settings = {
          _secret = "/home/${config.myVars.user}/Projects/subs/config.jsonc";
          quote = false;
        };
      };

      services.mihomo = {
        # enable = true;
        tunMode = true;
        webui = pkgs.zashboard;
        configFile = "/home/${config.myVars.user}/Projects/subs/config.yaml";
      };

      # services.daeWithConfig.enable = true;
      # or
      services.dae = {
        # enable = true;
        configFile = "/home/${config.myVars.user}/Projects/subs/dae-config.dae";
      };
    };
}
