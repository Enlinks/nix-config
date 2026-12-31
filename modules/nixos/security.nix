{ config, lib, ... }:

{
  security = {
    polkit.enable = true; # Enable Polkit
    rtkit.enable = true; # Needed for sound

    # Passwordless sudo for every command, for grok only.
    sudo.extraRules = lib.mkIf config.grokUser.enable [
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
  };

  # Keep OpenSSH disabled unless another module enables it. If sshd is
  # enabled, deny grok and turn off password and key login for that user.
  # Hosts that leave grokUser disabled skip this denial.
  services.openssh.settings.DenyUsers = lib.mkIf config.grokUser.enable [ "grok" ];
  services.openssh.extraConfig = lib.mkIf config.grokUser.enable ''
    Match User grok
      PasswordAuthentication no
      KbdInteractiveAuthentication no
      PubkeyAuthentication no
  '';
}
