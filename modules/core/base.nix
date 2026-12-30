{
  flake.modules.nixos.base =
    {
      lib,
      config,
      pkgs,
      ...
    }:
    {
      time.timeZone = lib.mkDefault "Asia/Shanghai";
      system.stateVersion = lib.mkDefault "26.05";

      services.btrfs.autoScrub.enable =
        config.fileSystems ? "/" && config.fileSystems."/".fsType == "btrfs";
      services.bcachefs.autoScrub.enable =
        config.fileSystems ? "/" && config.fileSystems."/".fsType == "bcachefs";

      documentation = {
        enable = lib.mkDefault false;
        doc.enable = lib.mkDefault false;
        info.enable = lib.mkDefault false;
        nixos.enable = lib.mkDefault false;
        # prevent fish module from generating cache in /var/cache/man
        man.cache.generateAtRuntime = false;
      };

      programs.command-not-found.enable = false;

      programs.nano = {
        enable = false;
        nanorc = ''
          set linenumbers
          set indicator
          set constantshow
          set guidestripe 80
          set spotlightcolor black,lightyellow
          set mouse
          set autoindent
          set tabsize 4
          set tabstospaces
          set smarthome
          set positionlog
          set zap
          bind ^Q exit all
          bind ^G cancel all
          bind ^S savefile main
          bind ^@ mark main
          bind ^C copy main
          bind ^V paste all
          bind ^X cut main
          bind ^Z undo main
          bind ^/ redo main
          bind ^F whereis all
          bind ^R replace main
          bind ^T gotoline main
        '';
      };
    };
}
