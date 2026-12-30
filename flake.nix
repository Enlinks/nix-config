{
  description = "Nixos config flake";

  inputs = {
    # July 2024 lock used by Ideapad generations 106/107: NixOS 24.11, Linux 6.6.36, systemd 255.6, glibc 2.39.
    nixpkgs.url = "github:nixos/nixpkgs/9f4128e00b0ae8ec65918efeba59db998750ead6";

    home-manager = {
      url = "github:nix-community/home-manager/6b7ce96f34b324e4e104abc30d06955d216bac71";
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
