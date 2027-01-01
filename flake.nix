{
  description = "NIX SAVE THE WORLD 🌏";

  outputs =
    inputs@{ omniflake, ... }:
    omniflake.flakes.flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [ (omniflake.flakes.import-tree ./modules) ];
    };

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
    # nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # nixpkgs.url = "git+file:///home/iab/Projects/nixpkgs/?ref=unstable";
    # nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-23.05";

    omniflake.url = "github:fzakaria/omniflake";
    omniflake.inputs.nixpkgs.follows = "nixpkgs";

    # shojiwm.url = "github:bea4dev/ShojiWM";
    # shojiwm.inputs.nixpkgs.follows = "nixpkgs";
    # shoji-bar.url = "github:bea4dev/shoji-bar-4";
    # shoji-bar.inputs.nixpkgs.follows = "nixpkgs";

    # guesthouse.url = "github:ruxnlabs/guesthouse";
    # guesthouse.inputs.nixpkgs.follows = "nixpkgs";

    # hyperbox.url = "github:daedlock/hyperbox";
    # hyperbox.inputs.nixpkgs.follows = "nixpkgs";
  };

  nixConfig = {
    # bash-prompt = "[nix]λ ";
  };
}
