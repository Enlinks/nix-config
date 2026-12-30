{
  description = "Nixos config flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-25.11";

    # NixOS 24.11 revision that packaged Linux 6.6.45 and amd-ucode 20240811.
    nixpkgs-kernel.url = "github:nixos/nixpkgs/c3aa7b8938b17aebd2deecf7be0636000d62a2b9";

    home-manager = {
      url = "github:nix-community/home-manager/release-25.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, ... }@inputs:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      nixosConfigurations = {
        enlinksIdeapad = nixpkgs.lib.nixosSystem {
          specialArgs = {inherit inputs;};
          modules = [
            ./hosts/enlinksIdeapad/configuration.nix
            inputs.home-manager.nixosModules.default
          ];
        };
        enlinksThinkpad = nixpkgs.lib.nixosSystem {
          specialArgs = {inherit inputs;};
          modules = [
            ./hosts/enlinksThinkpad/configuration.nix
            inputs.home-manager.nixosModules.default
          ];
        };
      };
    };
}
