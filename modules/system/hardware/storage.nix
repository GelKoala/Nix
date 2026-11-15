{ config, ... }:
{
  flake.modules = {
    nixos.storage =
      { pkgs, ... }:
      {
        home-manager.sharedModules = [ config.flake.modules.homeManager.storage ];

        environment.systemPackages = with pkgs; [
          exfatprogs
          gnome-disk-utility
          kdePackages.partitionmanager
        ];

        services.udisks2.enable = true;
        zramSwap.enable = true;
      };

    homeManager.storage = {
      services.udiskie = {
        enable = true;
        automount = true;
        tray = "never";
      };
    };
  };
}
