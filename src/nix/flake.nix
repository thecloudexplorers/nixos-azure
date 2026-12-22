{
  description = "Flake for generation of Azure VM Images, and related host configurations.";

  inputs = {
    # NOTE: Replace "nixos-YY.MM" with that which is in system.stateVersion of
    # configuration.nix. You can also use latter versions if you wish to
    # upgrade. Use "nixos-unstable" for the unstable branch of packages.
    nixpkgs = {
      url = "github:NixOS/nixpkgs/nixos-unstable";
    };
    # Enable Nix Community generators in this flake
    nixos-generators = {
      url = "github:nix-community/nixos-generators/master";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    # Disko partitions the target disk when converting an existing (stock)
    # VM into NixOS with nixos-anywhere
    disko = {
      url = "github:nix-community/disko";
      inputs = {
        nixpkgs = {
          follows = "nixpkgs";
        };
      };
    };
    # Ensure loading of VS Code extentions directly from the config
    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions/master";
    };
    # Load the Cloud Explorer NixOS common definitions here
    nix-modules-catalog = {
      url = "github:thecloudexplorers/nix-modules-catalog/main";
    };
  };
  outputs =
    inputs@{
      self,
      nixpkgs,
      nixos-generators,
      nix-modules-catalog,
      ...
    }:
    {
      packages.x86_64-linux = {
        azureBaseVm = nixos-generators.nixosGenerate {
          system = "x86_64-linux";
          specialArgs = { inherit (self) inputs outputs; };
          modules = [
            {
              # Pin nixpkgs to the flake input, so that the packages installed
              # come from the flake inputs.nixpkgs.url
              nix = {
                registry = {
                  nixpkgs = {
                    flake = nixpkgs;
                  };
                };
              };
            }
            # Import external repo modules like so:
            nix-modules-catalog.nixosModules.localization-en_nl
            # Import separate modules from the local flake like so:
            ./generators/azure/base-vm/configuration.nix
          ];
          format = "azure";
        };
        azureDevVm = nixos-generators.nixosGenerate {
          system = "x86_64-linux";
          specialArgs = { inherit (self) inputs outputs; };
          modules = [
            {
              # Pin nixpkgs to the flake input, so that the packages installed
              # come from the flake inputs.nixpkgs.url
              nix = {
                registry = {
                  nixpkgs = {
                    flake = nixpkgs;
                  };
                };
              };
            }
            # Import external repo modules like so:
            nix-modules-catalog.nixosModules.localization-en_nl
            # Import separate modules from the local flake like so:
            ./generators/azure/developer-vm/configuration.nix
          ];
          format = "azure";
        };
      };
      # nixos-anywhere target: converts a stock Azure VM into the developer VM
      # by wiping and repartitioning its OS disk (disko) over SSH. Run e.g.:
      #   nixos-anywhere --flake ./src/nix#azureDevVm root@<public-ip>
      nixosConfigurations.azureDevVm = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit (self) inputs outputs; };
        modules = [
          {
            # Pin nixpkgs to the flake input, same as the image builds above
            nix = {
              registry = {
                nixpkgs = {
                  flake = nixpkgs;
                };
              };
            };
          }
          # Import external repo modules like so:
          nix-modules-catalog.nixosModules.localization-en_nl
          # Import separate modules from the local flake like so:
          ./generators/azure/developer-vm/anywhere.nix
        ];
      };
    };
}
