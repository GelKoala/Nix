{ config, ... }:
{
  flake.modules = {
    nixos.storage =
      { pkgs, ... }:
      {
        home-manager.sharedModules = [ config.flake.modules.homeManager.storage ];

        # Ferramentas para exFAT e gerenciamento gráfico de discos e partições.
        environment.systemPackages = with pkgs; [
          exfatprogs
          gnome-disk-utility
          kdePackages.partitionmanager
        ];

        # UDisks fornece o serviço de discos usado pelo udiskie da sessão.
        services.udisks2.enable = true;
        # Swap comprimida em RAM, independente das partições do host.
        zramSwap.enable = true;
      };

    homeManager.storage = {
      # Monta mídias removíveis automaticamente, sem ícone na bandeja.
      services.udiskie = {
        enable = true;
        automount = true;
        tray = "never";
      };
    };
  };
}
