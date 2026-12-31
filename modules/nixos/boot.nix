{ lib, ... }:

{
  # Use the systemd-boot EFI boot loader.
  boot = {
    loader = {
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };
    # Enable systemd initrd TPM2 support. A host can disable this when
    # firmware reports a TPM the machine cannot use.
    initrd.systemd.tpm2.enable = lib.mkDefault true;
  };

  # Enable systemd TPM2 support. A host can disable this when firmware
  # reports a TPM the machine cannot use.
  systemd.tpm2.enable = lib.mkDefault true;
}
