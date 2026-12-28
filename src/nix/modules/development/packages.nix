{ lib, pkgs, ... }:

{
  # Define all system level packages to be added
  environment = {
    systemPackages = with pkgs; [
      # Package for secrets management
      git-credential-manager
      keepassxc
      # Add the following Microsoft packages
      azure-cli
      bicep
      microsoft-edge
      powershell
      # Various development tools/packages
      nixfmt-classic
      nixos-generators
      nixos-option
    ];
  };
  nixpkgs = {
    config = {
      # Single place for ALL unfree packages: allowUnfreePredicate
      # functions defined in several modules do not merge, so do not
      # set it anywhere else.
      allowUnfreePredicate =
        pkg:
        builtins.elem (lib.getName pkg) [
          "microsoft-edge"
          "microsoft-identity-broker"
          "vscode"
          "vscode-with-extensions"
        ];
    };
  };
}
