{
  # Enable KDE Plasma Desktop Environment
  services = {
    displayManager.sddm = {
      enable = true;
    };
    desktopManager.plasma6.enable = true;
    displayManager.defaultSession = "plasmax11";
  };

  # Exclude default applications
  #environment.plasma6.excludePackages = with pkgs.kedPackages; [
  #  plasma-browser-integration
  #];
}
