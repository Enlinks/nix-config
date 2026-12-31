{ config, lib, pkgs, ... }:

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
}
