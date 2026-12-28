{ inputs, ... }:
{
  flake.modules.nixos.xremap = { pkgs, ... }: {
    # https://github.com/xremap/nix-flake
    imports = [ inputs.omniflake.flakes.xremap.nixosModules.default ];

    hardware.uinput.enable = true;

    # https://github.com/xremap/xremap
    services.xremap = {
      enable = true;
      package = pkgs.xremap;
      config.modmap = [
        {
          name = "Global";
          remap = {
            CapsLock = {
              held = "Ctrl_L";
              alone = "CapsLock";
              alone_timeout_millis = 200;
            };
          };
        }
      ];
    };

  };
}
