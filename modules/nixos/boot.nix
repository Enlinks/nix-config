{
  # Use the systemd-boot EFI boot loader.
  boot = {
    loader = {
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };
    kernelParams = [ "ipv6.disable=1" ];
    # Skip the initrd wait for /dev/tpmrm0 when firmware reports a TPM the kernel cannot use.
    initrd.systemd.tpm2.enable = false;
  };

  # systemd waits up to 90 seconds for /dev/tpmrm0 when firmware reports a TPM.
  # A failing TPM self-test leaves that device missing and stalls boot.
  systemd.tpm2.enable = false;
}
