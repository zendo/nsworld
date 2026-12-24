{ inputs, ... }:
{
  # flake.overlays.default
  # imports = [ inputs.omniflake.flakes.flake-parts.flakeModules.easyOverlay ];

  # May cause nix-wrapper-modules gnused rebuild from source
  # perSystem =
  #   { config, ... }:
  #   {
  #     # Export flake.packages to flake.overlays.default
  #     overlayAttrs = config.packages;
  #   };

  flake.overlays = {
    # =====================================================
    # Adding Packages
    # =====================================================
    additions =
      final: prev:
      prev.lib.packagesFromDirectoryRecursive {
        inherit (prev) callPackage;
        directory = ../../pkgs;
      };

    # =====================================================
    # Inputs Overlays
    # =====================================================
    # nur = inputs.omniflake.flakes.nur.overlays;
    bun2nix = inputs.omniflake.flakes.bun2nix.overlays.default;
    llm-agents = inputs.omniflake.flakes.llm-agents-nix.overlays.shared-nixpkgs;
    # emacs-overlay = inputs.omniflake.flakes.emacs-overlay.overlays.default;

    nix-wrapper-modules = _: _: {
      nix-wrapper-modules = inputs.omniflake.flakes.nix-wrapper-modules;
    };

    # borrow deploy-rs' lib only, keep nixpkgs' deploy-rs package (no extra build)
    # nix eval .#nixosConfigurations.svp.pkgs.deploy-rs.deploy-rs.drvPath
    # nix eval nixpkgs#deploy-rs.drvPath
    deploy-rs = final: prev: {
      deploy-rs = prev.deploy-rs // {
        inherit (prev) deploy-rs;
        lib = (inputs.omniflake.flakes.deploy-rs.overlays.default final prev).deploy-rs.lib;
      };
    };

    # https://wiki.nixos.org/wiki/Flakes#Importing_packages_from_multiple_nixpkgs_branches
    # stable-packages = final: _prev: {
    #   stable = import inputs.nixpkgs-stable {
    #     inherit (final) system;
    #     config.allowUnfree = true;
    #   };
    # };

    # https://nixmultiverse.com/
    # flake.inputs.multiverse.multiverse.x86_64-linux.versionsOf "go"
    multiverse = final: prev: {
      multiverse = inputs.omniflake.flakes.nixpkgs-multiverse.lib.mkMultiverse {
        system = final.stdenv.hostPlatform.system;
        config.allowUnfree = true;
        # overlays = [
        # ];
      };
    };

    # =====================================================
    # Modifying Packages
    # =====================================================
    modifications = final: prev: {
      # foo = prev.callPackage ./foo/package.nix { };

      # sing-box = prev.sing-box.overrideAttrs (finalAttrs: {
      #   version = "1.15.0-alpha.13";
      #   src = prev.fetchFromGitHub {
      #     owner = "SagerNet";
      #     repo = "sing-box";
      #     tag = "v${finalAttrs.version}";
      #     hash = "sha256-1tP0gXUTLGVR32c11nypsZSx2FtBOmKMTJkt+7j/fJU=";
      #   };
      #   vendorHash = "sha256-xZWWzvyTrbaxqHG1UdKOVLOd5dPf9z6JfPJf3WeTm5Y=";
      # });

      # Remove attributes from set
      # gui-for-singbox = prev.gui-for-singbox.overrideAttrs (oldAttrs: {
      #   meta = builtins.removeAttrs oldAttrs.meta [
      #     "hydraPlatforms"
      #   ];
      # });

      # wrapProgram $out/bin/telegram-desktop --set QT_QPA_PLATFORM xcb
      # logseq-wayland = prev.symlinkJoin {
      #   name = "logseq";
      #   paths = [ prev.logseq ];
      #   nativeBuildInputs = [ prev.makeWrapper ];
      #   postBuild = ''
      #     wrapProgram $out/bin/logseq \
      #       --add-flags "--socket=wayland --enable-features=UseOzonePlatform --ozone-platform=wayland"
      #   '';
      # };

      # TERMINAL=xterm rclone-explorer
      rclone-browser = prev.rclone-browser.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [
          ./_custom/patches/rclone-browser-term.patch
        ];
      });

      # ---------------------------------------------------
      # Python Module Overlays
      # ---------------------------------------------------
      # nix build .#python3Packages.pyjokes
      pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
        (
          python-final: python-prev:
          prev.lib.packagesFromDirectoryRecursive {
            callPackage = python-final.callPackage;
            directory = ./_custom/python-modules;
          }
        )
        # (python-final: python-prev: {
        #   pyjokes = python-final.callPackage ./python-modules/pyjokes { };
        #   # foo = python-prev.foo.overridePythonAttrs (oldAttrs: {
        #   #   ...
        #   # });
        # })
      ];

      # ---------------------------------------------------
      # Gnome Extensions
      # ---------------------------------------------------
      # gnomeExtensions = prev.gnomeExtensions // {
      #   night-theme-switcher = prev.callPackage ./night-theme-switcher { };
      #
      #   aurora-shell = prev.gnomeExtensions.aurora-shell.overrideAttrs (oldAttrs: rec {
      #     version = "36";
      #     src = prev.fetchzip {
      #       url = "https://extensions.gnome.org/extension-data/aurora-shellluminusos.github.io.v${version}.shell-extension.zip";
      #       hash = "sha256-vmp+oAbnlou4Jh6fSl8D5aKGqK1DxP/Ne1UjepXL5Bo=";
      #       stripRoot = false;
      #     };
      #   });
      # };

      # ---------------------------------------------------
      # qt6Packages overrideScope
      # ---------------------------------------------------
      qt6Packages = prev.qt6Packages.overrideScope (
        _qt6final: qt6prev: {
          # fcitx5-configtool has lot of KDE frameworks dependencies
          fcitx5-with-addons = qt6prev.fcitx5-with-addons.override { withConfigtool = false; };

          # remove qtwebengine: 427 MiB
          fcitx5-chinese-addons =
            (qt6prev.fcitx5-chinese-addons.override { qtwebengine = null; }).overrideAttrs
              (oldAttrs: {
                cmakeFlags = (oldAttrs.cmakeFlags or [ ]) ++ [ "-DENABLE_BROWSER=Off" ];
              });
        }
      );

      # And etc...
    };
  };
}
