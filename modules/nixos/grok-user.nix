{ config, lib, pkgs, ... }:

let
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
  # Dedicated agent account. Password login stays locked, and this user
  # is not a display-manager auto-login target.
  users.users.grok = {
    isNormalUser = true;
    description = "Grok agent";
    hashedPassword = "!";
    openssh.authorizedKeys.keys = [ ];
    openssh.authorizedKeys.keyFiles = [ ];
  };

  assertions = [
    {
      assertion = config.services.displayManager.autoLogin.user != "grok";
      message = "grok must not be the display-manager auto-login user.";
    }
  ];

  # Re-lock the password on every activation. users.mutableUsers is true,
  # so a later passwd change would otherwise survive a rebuild.
  system.activationScripts.lockGrokPassword = lib.stringAfter [ "users" ] ''
    if ${pkgs.shadow}/bin/id -u grok >/dev/null 2>&1; then
      ${pkgs.shadow}/bin/usermod -p '!' grok
    fi
  '';

  # Keep OpenSSH disabled unless another module enables it. If sshd is
  # enabled, deny grok and turn off password and key login for that user.
  services.openssh.settings.DenyUsers = [ "grok" ];
  services.openssh.extraConfig = ''
    Match User grok
      PasswordAuthentication no
      KbdInteractiveAuthentication no
      PubkeyAuthentication no
  '';

  # Passwordless sudo for every command, for grok only.
  security.sudo.extraRules = [
    {
      users = [ "grok" ];
      commands = [
        {
          command = "ALL";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];

  # System service so the worker starts as grok without a grok login.
  systemd.services.cursor-agent-worker = {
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
