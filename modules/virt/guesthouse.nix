{ inputs, ... }:
{
  flake.modules.nixos.guesthouse = {
    imports = [ inputs.guesthouse.nixosModules.default ];
    programs.guesthouse.enable = true;
  };
}
