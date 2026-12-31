{
  description = "Nixos config flake";

  inputs = {
    # Latest NixOS 25.05. Kernel, systemd, firmware, microcode, and userspace
    # all come from this one revision.
    nixpkgs.url = "github:nixos/nixpkgs/ac62194c3917d5f474c1a844b6fd6da2db95077d";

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
