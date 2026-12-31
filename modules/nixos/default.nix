{ nixosConfigurationName, ... }:

{
  imports =
    [
      ./boot.nix
      ./gc.nix
      ./packages.nix
      ./homeManager.nix
      ./security.nix
      ./services.nix
      ./sound.nix
      ./systemd.nix
      ./user.nix
    ];
  # Set your time zone.
  time.timeZone = "America/New_york";

  superUser.enable = true;
  superUser.userName = "enlinks";

  nix = {
    settings = {
      experimental-features = [ "nix-command" "flakes" ]; # Experimental-features which are needed.
      trusted-users = [ "root" "enlinks" ];
    };
    # Automatically creates syslink to duplicate files to clear space
    optimise = {
      automatic = true;
      dates = [ "Mon *-*-* 02:00:00" ];
    };
  };

  # Rebuild this flake output from GitHub main late Sunday night.
  # Hostnames do not match nixosConfigurations names, so the flake attr is explicit.
  system.autoUpgrade = {
    enable = true;
    flake = "github:Enlinks/nix-config#${nixosConfigurationName}";
    upgrade = false;
    dates = "Sun *-*-* 23:00:00";
  };
}
