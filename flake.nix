{
  description = "Nixos config flake";

  inputs = {
    # Generation 90: NixOS 24.11, Linux 6.6.45, systemd 256.4, glibc 2.39.
    nixpkgs.url = "github:nixos/nixpkgs/c3aa7b8938b17aebd2deecf7be0636000d62a2b9";

    home-manager = {
      url = "github:nix-community/home-manager/release-24.11";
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
