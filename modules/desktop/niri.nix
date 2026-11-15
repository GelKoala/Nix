{ config, ... }:
let
  homeModule = config.flake.modules.homeManager.niri;
  noctaliaModule = config.flake.modules.nixos.noctalia;
in
{
  flake.modules = {
    nixos.niri = {
      # O KDL compartilhado usa Noctalia no painel, launcher e atalhos.
      imports = [ noctaliaModule ];
      programs.niri.enable = true;
      home-manager.sharedModules = [ homeModule ];

      # O módulo nativo preserva o PATH importado por niri-session e já evita
      # reinícios no rebuild. Também preservamos a sessão durante a parada.
      systemd.user.services.niri.stopIfChanged = false;
    };

    homeManager.niri =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      {
        xdg.configFile."niri/config.kdl".source =
          config.lib.file.mkOutOfStoreSymlink "${config.revachol.configDirectory}/modules/desktop/_niri/config.kdl";
        xdg.configFile."niri/host.kdl".text = lib.mkDefault "";

        home.packages = [ pkgs.xwayland-satellite ];
      };
  };
}
