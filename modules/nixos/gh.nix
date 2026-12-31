{ pkgs, ... }:

{
  # System package for every host that imports the shared NixOS modules.
  environment.systemPackages = [
    pkgs.gh
  ];
}
