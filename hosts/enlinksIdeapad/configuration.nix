# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, inputs, ... }:

let
  pkgsBoot = import inputs.nixpkgs-boot {
    inherit (pkgs.stdenv.hostPlatform) system;
    config.allowUnfree = true;
  };

  # Userspace nixpkgs c3aa7b89 instantiates systemdMinimal with
  # systemd.override { withLibarchive = false; ... }. The boot-pin systemd
  # 255.6 function does not accept withLibarchive. Keep the boot-pin package
  # and drop override arguments it does not take. The 24.11 systemd module
  # also reads package.withTpm2Tss, which this 255.6 build enables but does
  # not export in passthru.
  systemdBootFunArgs = builtins.functionArgs (
    import "${inputs.nixpkgs-boot}/pkgs/os-specific/linux/systemd/default.nix"
  );
  filterSystemdOverride = override:
    if builtins.isFunction override then
      orig: builtins.intersectAttrs systemdBootFunArgs (override orig)
    else
      builtins.intersectAttrs systemdBootFunArgs override;
  wrapBootSystemd = pkg:
    pkg
    // {
      withTpm2Tss = pkg.withTpm2Tss or true;
      override = override:
        wrapBootSystemd (pkg.override (filterSystemdOverride override));
    };
  systemdBoot = wrapBootSystemd pkgsBoot.systemd;
in
{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ../../modules/nixos/default.nix
      #../../modules/nixos/hyperland.nix
      ../../modules/nixos/plasmax11.nix
      inputs.home-manager.nixosModules.default
    ];

  # Keep firmware, early microcode, scripted-initrd tools, util-linux, and Nix
  # on the already-built boot pin so the next rebuild can reuse those store paths.
  nixpkgs.overlays = [
    (final: prev: {
      linux-firmware = pkgsBoot.linux-firmware;
      microcodeAmd = pkgsBoot.microcodeAmd;
      wireless-regdb = pkgsBoot.wireless-regdb;
      systemd = systemdBoot;
      busybox = pkgsBoot.busybox;
      kmod = pkgsBoot.kmod;
      util-linux = pkgsBoot.util-linux;
      util-linuxMinimal = pkgsBoot.util-linuxMinimal;
      nix = pkgsBoot.nix;
    })
  ];

  boot = {
    # Default linuxPackages on the boot pin is Linux 6.6.36.
    kernelPackages = pkgsBoot.linuxPackages;
    # Keep the scripted initrd used by the currently booting generation.
    initrd.systemd.enable = false;
    # NixOS appends loglevel=4 from boot.consoleLogLevel.
    kernelParams = [ "ipv6.disable=1" ];
    #initrd.kernelModules = [ "amdgpu" ];   Testing things to try and enable amdgpu driver instead of radeon
    #kernelPackages = pkgs.linuxPackages_6_1;
    #kernelParams = [ "iommu=pt" "iommu=soft" ];
    #kernelParams = [ "radeon.si_support=0" "amdgpu.si_support=1" "amdgpu.dc=0" ]; "ivrs_ioapic[32]=00:14.0"
    # for Southern Islands (SI i.e. GCN 1) cards
    #kernelParams = [ "radeon.si_support=0" "amdgpu.si_support=1" ];
    # for Sea Islands (CIK i.e. GCN 2) cards "amdgpu.modeset=1" "amdgpu.dpm=1"
    #kernelParams = [ "radeon.si_support=0" "amdgpu.si_support=1" "radeon.cik_support=0" "amdgpu.cik_support=1" "amdgpu.dc=1" ];
  };

  systemd.package = systemdBoot;
  nix.package = pkgsBoot.nix;

  networking = {
    hostName = "Enlinks-Ideapad"; # Define your hostname.
    #enableIPv6 = false; # Not sure if needed https://github.com/NixOS/nixpkgs/issues/87802
    networkmanager.enable = true;  # Easiest to use and most distros use this by default.
    firewall = {
      enable = true; # enable and open ports in the firewall.
      #allowedTCPPorts = [ ... ];
      #allowedUDPPorts = [ ... ];
    };
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  hardware.enableRedistributableFirmware = true;

  #services.xserver.videoDrivers = [ "modesetting" ];

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment = {
    systemPackages = with pkgs; [
      vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
      neovim

      # Tools
      aha
      clinfo
      git
      mesa-demos
      htop
      iotop
      fastfetch
      nmap
      pciutils
      unzip
      vulkan-tools
      wget
      zip
      dmidecode

      kdePackages.kate # Terminal
      
      # Apps
      (pkgs.firefox.overrideAttrs (old: {
        buildCommand =
          old.buildCommand
          + ''
            substituteInPlace $out/bin/firefox --replace "exec -a" "MOZ_ENABLE_WAYLAND=0 exec -a"
          '';
      }))
      signal-desktop
    ];
  };

  # Pause automatic GC the same way as the local generation 107 troubleshooting edit.
  nix.gc.automatic = lib.mkForce false;

  # DO NOT CHANGE, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion.
  system.stateVersion = "23.11"; # Did you read the comment?
  # system.copySystemConfiguration = true; # Copy the NixOS configuration file (/run/current-system/configuration.nix) NOT SUPPORTED WITH FLAKES!
}
