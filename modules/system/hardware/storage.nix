{ ... }:
{
  flake.modules.nixos.storage =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        exfatprogs
        gnome-disk-utility
        kdePackages.partitionmanager
      ];

      services.udisks2.enable = true;
      zramSwap.enable = true;
    };
}
