{ config, lib, ... }:

let
  cfg = config.superUser;
  grokCfg = config.grokUser;
in
{
  options.superUser = {
    enable = lib.mkEnableOption "enable super user module";
    userName = lib.mkOption {
      default = "admin";
      description = "username";
    };
  };

  options.grokUser = {
    enable = lib.mkEnableOption "the locked grok agent user";
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      users.users.${cfg.userName} = {
        isNormalUser = true;
        extraGroups = [ "wheel" "networkmanager" "audio" "video" ];
      };
    })
    (lib.mkIf grokCfg.enable {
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
    })
  ];
}
