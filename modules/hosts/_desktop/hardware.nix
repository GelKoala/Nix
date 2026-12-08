# O instalador gera hardware.local.nix para os discos da nova instalação.
{
  config,
  lib,
  pkgs,
  modulesPath,
  ...
}:

let
  localHardware = ./hardware.local.nix;
  hasLocalHardware = builtins.pathExists localHardware;
in
{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ]
    ++ lib.optional hasLocalHardware localHardware;
  boot = {
    initrd.availableKernelModules = [
      "xhci_pci"
      "ahci"
      "usbhid"
      "usb_storage"
      "sd_mod"
    ];
    initrd.kernelModules = [ ];
    kernelModules = [ "kvm-intel" ];
    kernelParams = [
      "usbcore.autosuspend=-1"
      "usbhid.mousepoll=1"
    ];
    extraModulePackages = [ ];
  };
  fileSystems = lib.mkIf (!hasLocalHardware) {
    "/" = {
      device = "/dev/disk/by-uuid/17a7ec9a-b1de-4810-b532-fe9ef7319b08";
      fsType = "ext4";
    };
    "/boot" = {
      device = "/dev/disk/by-uuid/40AB-5BBB";
      fsType = "vfat";
      options = [
        "fmask=0077"
        "dmask=0077"
      ];
    };
    "/storage" = {
      device = "/dev/disk/by-uuid/363af083-f816-44d5-95a6-f098aef4d67c";
      fsType = "btrfs";
    };
  };
  swapDevices = lib.mkIf (!hasLocalHardware) [
    { device = "/dev/disk/by-uuid/e01b9385-5469-43d0-a340-a1dacf646491"; }
  ];
  services.fstrim.enable = true;
  powerManagement.cpuFreqGovernor = "performance";
  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
