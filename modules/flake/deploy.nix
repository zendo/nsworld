{ config, inputs, ... }:
let
  inherit (config.flake) nixosConfigurations;

  mkDeployHost =
    name: nixosConfigurations.${name}.pkgs.deploy-rs.lib.activate.nixos nixosConfigurations.${name};
in
{
  # ╭─────────────────────────────────────────────────────╮
  # │ Colmena                                             │
  # ╰─────────────────────────────────────────────────────╯
  flake.colmenaHive = inputs.nixpkgs.legacyPackages.x86_64-linux.colmena.makeHive {
    meta = {
      nixpkgs = import inputs.nixpkgs {
        system = "x86_64-linux";
        overlays = [ ];
      };
      # Reuse each node's specific Nixpkgs instance and platform configuration.
      # nodeNixpkgs = builtins.mapAttrs (_: node: node.pkgs) nixosConfigurations;
      # nodeSpecialArgs = builtins.mapAttrs (_: node: node._module.specialArgs) nixosConfigurations;
    };

    # colmena apply-local --sudo
    yoga = {
      imports = nixosConfigurations."yoga"._module.args.modules;
      deployment = {
        targetHost = "yoga";
        targetUser = "iab";
        allowLocalDeployment = true;
      };
    };

    # colmena apply --no-substitutes --on svp
    svp = {
      imports = nixosConfigurations."svp"._module.args.modules;
      deployment = {
        targetHost = "svp";
      };
    };

    rmt = {
      imports = nixosConfigurations."rmt"._module.args.modules;
      deployment = {
        targetHost = "rmt";
        # buildOnTarget = true; # build by yourself.
      };
    };
  };

  # ╭─────────────────────────────────────────────────────╮
  # │ deploy-rs                                           │
  # ╰─────────────────────────────────────────────────────╯
  flake.deploy = {
    sshUser = "root";
    autoRollback = false;
    magicRollback = false;
    fastConnection = true; # copy from ssh
    nodes = {
      # deploy -s --fast-connection true .#svp
      "svp" = {
        hostname = "svp";
        profiles.system = {
          path = mkDeployHost "svp";
        };
      };

      "rmt" = {
        hostname = "rmt";
        profiles.system = {
          path = mkDeployHost "rmt";
        };
      };
    };
  };

  perSystem =
    { inputs', pkgs, ... }:
    {
      # nix flake show
      # nix build .#checks.x86_64-linux.deploy-schema
      checks = pkgs.deploy-rs.lib.deployChecks config.flake.deploy;

      devshells.nsw-deploy = {
        packages = [
          pkgs.disko
          pkgs.nixos-anywhere
          pkgs.colmena
          pkgs.deploy-rs
          # inputs'.colmena.packages.colmena
          # inputs'.deploy-rs.packages.deploy-rs
          inputs'.nixpkgs.legacyPackages.nixos-rebuild-ng
        ];
      };
    };
}
