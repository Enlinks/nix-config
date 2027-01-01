{ config, lib, pkgs, ... }:

let
  cfg = config.sharedPackages;
  packageName = pkg: pkg.pname or (lib.getName pkg);
  skippedNames = map packageName cfg.exclude;
in
{
  options.sharedPackages.exclude = lib.mkOption {
    type = lib.types.listOf lib.types.package;
    default = [ ];
    example = lib.literalExpression "[ pkgs.firefox ]";
    description = ''
      Packages to omit from the shared system package list.
      environment.systemPackages concatenates every definition, so a host
      cannot drop a shared package by leaving it out of its own list.
      This option filters the shared list before it is added.
    '';
  };

  config = {
    # Unfree packages in this list, such as Cursor, need this on every host.
    nixpkgs.config.allowUnfree = true;

    environment.systemPackages = lib.filter
      (pkg: !(builtins.elem (packageName pkg) skippedNames))
      (with pkgs; [
        vim
        neovim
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
        kdePackages.kate
        firefox
        gh
        cursor-cli
        code-cursor
        # Network troubleshooting. nmap is already in the list above.
        iproute2
        traceroute
        mtr
        tcpdump
        dnsutils
        whois
        ethtool
        iperf3
        speedtest-cli
        socat
        netcat
        conntrack-tools
        nftables
        # Packet capture, SNMP, LLDP, and extra path tools.
        wireshark
        tshark
        hping
        net-snmp
        lldpd
        iftop
        # Home-network discovery.
        arp-scan
        avahi
        fping
        samba
        net-tools
        # Wireless scanning.
        iw
        wirelesstools
        wavemon
        aircrack-ng
        # Diagrams.
        drawio
        graphviz
        # EFI boot entries.
        efibootmgr
      ]);
  };
}
