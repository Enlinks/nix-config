{
  # Enable KDE Plasma Desktop Environment
  services = {
    displayManager.sddm = {
      enable = true;
    };
    desktopManager.plasma6.enable = true;
    # Plasma 6.8 in NixOS 26.11 only provides the "plasma" Wayland session.
    # The previous plasmax11 X11 session is gone, so evaluation requires this name.
    displayManager.defaultSession = "plasma";
  };

  # Exclude default applications
  #environment.plasma6.excludePackages = with pkgs.kedPackages; [
  #  plasma-browser-integration
  #];
}
