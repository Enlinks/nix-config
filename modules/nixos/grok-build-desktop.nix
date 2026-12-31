{ pkgs, ... }:

{
  # System package for every host that imports the shared NixOS modules.
  # Host configs already allow unfree packages.
  environment.systemPackages = [
    pkgs.code-cursor
  ];
}
