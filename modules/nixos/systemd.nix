{ config, lib, pkgs, ... }:

{
  # OOM configuration
  systemd = {
    # Create a seperate slice for nix-daemon that is
    # memory-managed by the userspace systemd-oomd killer
    slices."nix-daemon".sliceConfig = {
      ManagedOOMMemoryPressure = "kill";
      ManagedOOMMemoryPressureLimit = "90%";
    };
    services."nix-daemon".serviceConfig = {
      Slice = "nix-daemon.slice";
      # If a kernel-level OOM event does occur anyway,
      # strongly prefer killing nix-daemon child processes
      OOMScoreAdjust = 1000;
    };
  };

  # Re-lock the password on every activation. users.mutableUsers is true,
  # so a later passwd change would otherwise survive a rebuild.
  # Hosts that leave grokUser disabled skip this script.
  system.activationScripts.lockGrokPassword = lib.mkIf config.grokUser.enable (
    lib.stringAfter [ "users" ] ''
      if ${pkgs.shadow}/bin/id -u grok >/dev/null 2>&1; then
        ${pkgs.shadow}/bin/usermod -p '!' grok
      fi
    ''
  );
}
