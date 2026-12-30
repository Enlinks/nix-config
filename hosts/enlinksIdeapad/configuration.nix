# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, inputs, ... }:

let
  # Import the July boot pin for one host platform. Overlays run once per
  # pkgs splice, including pkgsi686Linux, so the boot packages have to match
  # that splice. A single x86_64 import made the 32-bit procps build link
  # against x86_64 libsystemd, which ld skipped as incompatible.
  bootPkgsFor = system: import inputs.nixpkgs-boot {
    inherit system;
    config.allowUnfree = true;
  };

  pkgsBoot = bootPkgsFor pkgs.stdenv.hostPlatform.system;

  # Latest NixOS 24.11 instantiates systemdMinimal with
  # systemd.override { withLibarchive = false; ... }. The boot-pin systemd
  # 255.6 function does not accept withLibarchive. Keep the boot-pin package
  # and drop override arguments it does not take. The 24.11 systemd module
  # also reads package.withTpm2Tss, which this 255.6 build enables but does
  # not export in passthru. Latest 24.11 packages such as colord also read
  # udev.meta.pkgConfigModules, which systemd 255.6 does not publish.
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
      meta = (pkg.meta or { }) // {
        pkgConfigModules = pkg.meta.pkgConfigModules or [
          "libsystemd"
          "libudev"
          "systemd"
          "udev"
        ];
      };
      override = override:
        wrapBootSystemd (pkg.override (filterSystemdOverride override));
    };
  systemdBoot = wrapBootSystemd pkgsBoot.systemd;

  # extra-utils copies the dynamic loader from pkgs.stdenv.cc.libc, which
  # follows userspace glibc 2.40. Keep that module, but copy the generation
  # 108 loader so it matches the boot-pin libc. Overlaying glibc would not
  # change stdenv, and pinning stdenv would rebuild userspace.
  # Import the boot pin here without pkgs, because this path is used in imports.
  pkgsBootInitrd = bootPkgsFor "x86_64-linux";
  stage1Source = builtins.readFile "${inputs.nixpkgs}/nixos/modules/system/boot/stage-1.nix";
  stage1BootGlibc = builtins.replaceStrings
    [
      ''
          pkgs,
          ...
        }:
      ''
      "src = ./stage-1-init.sh;"
      "./secret-dropbear-key;"
      "cp -pv \${pkgs.stdenv.cc.libc.out}/lib/ld*.so.? $out/lib"
    ]
    [
      ''
          pkgs,
          bootGlibc,
          ...
        }:
      ''
      "src = ${inputs.nixpkgs}/nixos/modules/system/boot/stage-1-init.sh;"
      ''"./secret-dropbear-key";''
      "cp -pv \${bootGlibc}/lib/ld*.so.? $out/lib"
    ]
    stage1Source;
in
{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ../../modules/nixos/default.nix
      #../../modules/nixos/hyperland.nix
      ../../modules/nixos/plasmax11.nix
      inputs.home-manager.nixosModules.default
      "${pkgsBootInitrd.writeText "stage-1-boot-glibc.nix" stage1BootGlibc}"
    ];

  disabledModules = [ "system/boot/stage-1.nix" ];

  # Pass the boot-pin glibc through module arguments so extra-utils keeps a
  # store reference to glibc 2.39 instead of a context-free path string.
  _module.args.bootGlibc = pkgsBootInitrd.glibc;

  # Keep firmware, early microcode, scripted-initrd tools, util-linux, and Nix
  # on the already-built boot pin so the next rebuild can reuse those store paths.
  # Use prev.stdenv so each splice, including i686, gets the matching boot-pin
  # libraries. systemd stays 255.6; only the architecture of the overlay changes.
  # extra-utils also copies lvm2 and e2fsprogs, so those stay on the boot pin
  # with the glibc 2.39 loader and libc.
  nixpkgs.overlays = [
    (final: prev:
      let
        bootPkgs = bootPkgsFor prev.stdenv.hostPlatform.system;
      in {
        linux-firmware = bootPkgs.linux-firmware;
        microcodeAmd = bootPkgs.microcodeAmd;
        wireless-regdb = bootPkgs.wireless-regdb;
        systemd = wrapBootSystemd bootPkgs.systemd;
        busybox = bootPkgs.busybox;
        kmod = bootPkgs.kmod;
        util-linux = bootPkgs.util-linux;
        util-linuxMinimal = bootPkgs.util-linuxMinimal;
        lvm2 = bootPkgs.lvm2;
        e2fsprogs = bootPkgs.e2fsprogs;
        nix = bootPkgs.nix;
      })
  ];

  assertions = [
    {
      assertion =
        stage1BootGlibc != stage1Source
        && lib.hasInfix "bootGlibc," stage1BootGlibc
        && lib.hasInfix "nixos/modules/system/boot/stage-1-init.sh;" stage1BootGlibc
        && !(lib.hasInfix "src = ./stage-1-init.sh;" stage1BootGlibc)
        && lib.hasInfix "cp -pv \${bootGlibc}/lib/ld*.so.? $out/lib" stage1BootGlibc;
      message = "Could not point the scripted initrd loader copy at the boot-pin glibc.";
    }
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
