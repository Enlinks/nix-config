{ config, pkgs, lib, osConfig ? { }, ... }:

let
  # Ideapad defines grok and runs the worker as a system service.
  # Other hosts keep this Home Manager user unit.
  grokWorkerHost = ((osConfig.users or { }).users or { }) ? grok;

  # Launch the system cursor-agent. Choose the worker directory at
  # runtime so this unit stays the same on every host.
  cursorAgentWorker = pkgs.writeShellScript "cursor-agent-worker" ''
    set -eu
    worker_dir="${config.home.homeDirectory}/code/nixos"
    if [ ! -d "$worker_dir" ]; then
      worker_dir="${config.home.homeDirectory}"
    fi
    cd "$worker_dir"
    exec /run/current-system/sw/bin/cursor-agent worker start --worker-dir "$worker_dir"
  '';
in
{
  # Home Manager needs a bit of information about you and the paths it should
  # manage.
  home.username = "enlinks";
  home.homeDirectory = "/home/enlinks";

  # This value determines the Home Manager release that your configuration is
  # compatible with. This helps avoid breakage when a new Home Manager release
  # introduces backwards incompatible changes.
  #
  # You should not change this value, even if you update Home Manager. If you do
  # want to update the value, then make sure to first check the Home Manager
  # release notes.
  home.stateVersion = "23.11"; # Please read the comment before changing.

  # The home.packages option allows you to install Nix packages into your
  # environment.
  home.packages = [
    # # Adds the 'hello' command to your environment. It prints a friendly
    # # "Hello, world!" when run.
    # pkgs.hello

    # # It is sometimes useful to fine-tune packages, for example, by applying
    # # overrides. You can do that directly here, just don't forget the
    # # parentheses. Maybe you want to install Nerd Fonts with a limited number of
    # # fonts?
    # (pkgs.nerdfonts.override { fonts = [ "FantasqueSansMono" ]; })

    # # You can also create simple shell scripts directly inside your
    # # configuration. For example, this adds a command 'my-hello' to your
    # # environment:
    # (pkgs.writeShellScriptBin "my-hello" ''
    #   echo "Hello, ${config.home.username}!"
    # '')
  ];

  # Home Manager is pretty good at managing dotfiles. The primary way to manage
  # plain files is through 'home.file'.
  home.file = {
    # # Building this configuration will create a copy of 'dotfiles/screenrc' in
    # # the Nix store. Activating the configuration will then make '~/.screenrc' a
    # # symlink to the Nix store copy.
    # ".screenrc".source = dotfiles/screenrc;

    # # You can also set the file content immediately.
    # ".gradle/gradle.properties".text = ''
    #   org.gradle.console=verbose
    #   org.gradle.daemon.idletimeout=3600000
    # '';
  };

  # Home Manager can also manage your environment variables through
  # 'home.sessionVariables'. If you don't want to manage your shell through Home
  # Manager then you have to manually source 'hm-session-vars.sh' located at
  # either
  #
  #  ~/.nix-profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  /etc/profiles/per-user/enlinks/etc/profile.d/hm-session-vars.sh
  #
  home.sessionVariables = {
    # EDITOR = "emacs";
  };

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
// lib.optionalAttrs grokWorkerHost {
  # Do not start the old user worker as enlinks. A leftover enable
  # symlink cannot start this unit because the condition path is absent.
  systemd.user.services.cursor-agent-worker = {
    Unit = {
      Description = "Disabled; the system worker runs as grok";
      ConditionPathExists = "/run/cursor-agent-worker-user-unit-disabled";
    };
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.coreutils}/bin/true";
    };
  };

  xdg.configFile."systemd/user/cursor-agent-worker.service".force = true;
}
// lib.optionalAttrs (!grokWorkerHost) {
  # Replace the current user worker unit on the next Home Manager
  # activation. That activation happens with a later rebuild, not here.
  # The CLI itself is installed by the shared NixOS module.
  systemd.user.services.cursor-agent-worker = {
    Unit = {
      Description = "Grok Build agent worker";
      After = [ "network-online.target" ];
      Wants = [ "network-online.target" ];
    };
    Service = {
      Type = "simple";
      # System cursor-agent only. Worker name defaults to the hostname.
      ExecStart = "${cursorAgentWorker}";
      Restart = "on-failure";
      RestartSec = 15;
      WorkingDirectory = config.home.homeDirectory;
      Environment = [
        "PATH=/etc/profiles/per-user/${config.home.username}/bin:/run/current-system/sw/bin"
      ];
      UnsetEnvironment = [
        "LD_LIBRARY_PATH"
      ];
    };
    Install = {
      WantedBy = [ "default.target" ];
    };
  };

  xdg.configFile."systemd/user/cursor-agent-worker.service".force = true;
  xdg.configFile."systemd/user/default.target.wants/cursor-agent-worker.service".force = true;
}
