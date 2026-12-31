{ config, lib, pkgs, ... }:

let
  grokCfg = config.grokUser;
  workerCheckout = "/home/enlinks/code/nixos";

  # Give grok access to the existing checkout without a login session
  # and without opening the rest of the enlinks home directory.
  grantWorkerDirAccess = pkgs.writeShellScript "grant-grok-worker-dir" ''
    set -eu
    if [ -d /home/enlinks ]; then
      ${pkgs.acl}/bin/setfacl -m u:grok:--x /home/enlinks
    fi
    if [ -d /home/enlinks/code ]; then
      ${pkgs.acl}/bin/setfacl -m u:grok:--x /home/enlinks/code
    fi
    if [ -d ${workerCheckout} ]; then
      ${pkgs.acl}/bin/setfacl -R -m u:grok:rwX ${workerCheckout}
      ${pkgs.acl}/bin/setfacl -R -d -m u:grok:rwX ${workerCheckout}
    fi
  '';

  # Launch the system cursor-agent as grok. Prefer the existing
  # checkout; otherwise use grok's own home directory.
  cursorAgentWorker = pkgs.writeShellScript "cursor-agent-worker-grok" ''
    set -eu
    worker_dir="${workerCheckout}"
    if [ ! -d "$worker_dir" ]; then
      worker_dir="/home/grok"
    fi
    export GIT_CONFIG_COUNT=1
    export GIT_CONFIG_KEY_0=safe.directory
    export GIT_CONFIG_VALUE_0="$worker_dir"
    cd "$worker_dir"
    exec /run/current-system/sw/bin/cursor-agent worker start --worker-dir "$worker_dir"
  '';
in
{
  networking = {
    networkmanager.enable = true;
    firewall.enable = true;
  };

  services = {
    fstrim.enable = true; # TRIM support for SSD
    fwupd.enable = true; # fwupd daemon for firmware updates
    pipewire = {
      enable = true; # Enables pipewire for sound
      alsa = {
        enable = true;
        support32Bit = true;
      };
      pulse.enable = true;
    };
    printing.enable = true; # Enable CUPS to print documents.
    xserver = {
      enable = true; # Enable the X11 windowing system.
      xkb.layout = "us"; # Configure keymap in X11
    };
  };

  # System service so the worker starts as grok without a grok login.
  # Hosts that leave grokUser disabled do not define this unit.
  systemd.services.cursor-agent-worker = lib.mkIf grokCfg.enable {
    description = "Grok Build agent worker";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    serviceConfig = {
      Type = "simple";
      User = "grok";
      Group = "users";
      ExecStartPre = "+${grantWorkerDirAccess}";
      ExecStart = "${cursorAgentWorker}";
      Restart = "on-failure";
      RestartSec = 15;
      WorkingDirectory = "/home/grok";
      Environment = [
        "HOME=/home/grok"
        "PATH=/run/current-system/sw/bin"
      ];
      UnsetEnvironment = [
        "LD_LIBRARY_PATH"
      ];
    };
  };
}
