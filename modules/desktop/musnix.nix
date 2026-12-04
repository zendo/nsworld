{ inputs, ... }:
{
  flake.modules.nixos.musnix = {
    imports = [ inputs.omniflake.flakes.musnix.nixosModules.musnix ];
    musnix.enable = true;
  };
}
