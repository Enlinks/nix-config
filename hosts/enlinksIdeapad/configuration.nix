# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ lib, pkgs, inputs, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ../../modules/nixos/default.nix
      #../../modules/nixos/hyperland.nix
      ../../modules/nixos/plasmax11.nix
      inputs.home-manager.nixosModules.default
    ];

  boot = {
    # NixOS appends loglevel=4 from boot.consoleLogLevel.
    # Current NixOS adds lsm=landlock,yama,bpf by default.
    kernelParams = [ "ipv6.disable=1" ];
    loader = {
      # Shared boot.nix still enables systemd-boot. Override it only on this laptop.
      systemd-boot.enable = lib.mkForce false;
      # Stop managing GRUB here so Limine can install. Leave the existing
      # GRUB files and NixOS-boot firmware entry in place until a later
      # boot proves Limine works. Do not delete GRUB in this change.
      grub.enable = false;
      limine = {
        enable = true;
        efiSupport = true;
        # The 500M ESP cannot hold copies of every generation.
        # Four entries keep a generation menu after the next rebuilds.
        maxGenerations = 4;
        extraEntries = ''
          /GRUB
            comment: Existing GRUB install, kept until Limine is proven
            protocol: efi
            path: boot():/EFI/NixOS-boot/grubx64.efi
        '';
      };
    };
    # Aged Ideapad TPM hardware stalls boot. Keep both systemd TPM2 waits off.
    initrd.systemd.tpm2.enable = false;
    #initrd.kernelModules = [ "amdgpu" ];   Testing things to try and enable amdgpu driver instead of radeon
    #kernelPackages = pkgs.linuxPackages_6_1;
    #kernelParams = [ "iommu=pt" "iommu=soft" ];
    #kernelParams = [ "radeon.si_support=0" "amdgpu.si_support=1" "amdgpu.dc=0" ]; "ivrs_ioapic[32]=00:14.0"
    # for Southern Islands (SI i.e. GCN 1) cards
    #kernelParams = [ "radeon.si_support=0" "amdgpu.si_support=1" ];
    # for Sea Islands (CIK i.e. GCN 2) cards "amdgpu.modeset=1" "amdgpu.dpm=1"
    #kernelParams = [ "radeon.si_support=0" "amdgpu.si_support=1" "radeon.cik_support=0" "amdgpu.cik_support=1" "amdgpu.dc=1" ];
  };

  systemd.tpm2.enable = false;

  # Shared default.nix sets America/New_york. Keep that module unchanged and
  # use Central on this laptop only.
  time.timeZone = lib.mkForce "America/Chicago";

  networking.hostName = "Enlinks-Ideapad"; # Define your hostname.

  # Locked agent account and system worker. Other hosts leave this off.
  grokUser.enable = true;

  hardware.enableRedistributableFirmware = true;

  # Auto-login through SDDM, which plasmax11.nix already enables.
  # defaultSession is already set to plasma.
  services.displayManager.autoLogin = {
    enable = true;
    user = "enlinks";
  };

  #services.xserver.videoDrivers = [ "modesetting" ];

  # This laptop still needs Firefox on X11. Skip the shared Firefox package
  # and install the Wayland-disabled wrapper instead.
  sharedPackages.exclude = [ pkgs.firefox ];
  environment.systemPackages = [
    (pkgs.firefox.overrideAttrs (old: {
      buildCommand =
        old.buildCommand
        + ''
          substituteInPlace $out/bin/firefox --replace "exec -a" "MOZ_ENABLE_WAYLAND=0 exec -a"
        '';
    }))
  ];

  # DO NOT CHANGE, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion.
  system.stateVersion = "23.11"; # Did you read the comment?
  # system.copySystemConfiguration = true; # Copy the NixOS configuration file (/run/current-system/configuration.nix) NOT SUPPORTED WITH FLAKES!
}
