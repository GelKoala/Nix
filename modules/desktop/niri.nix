{ config, ... }:
let
  homeModule = config.flake.modules.homeManager.niri;
  noctaliaModule = config.flake.modules.nixos.noctalia;
in
{
  flake.modules = {
    # Sistema — disponibiliza a sessão e integra o painel Noctalia.
    nixos.niri = {
      # O KDL compartilhado usa Noctalia no painel, launcher e atalhos.
      imports = [ noctaliaModule ];
      programs.niri.enable = true;
      home-manager.sharedModules = [ homeModule ];

      # Evita o travamento do Nautilus ao exibir o seletor de arquivos.
      xdg.portal.config.niri."org.freedesktop.impl.portal.FileChooser" = "gtk";

      # O módulo nativo preserva o PATH importado por niri-session e já evita
      # reinícios no rebuild. Também preservamos a sessão durante a parada.
      systemd.user.services.niri.stopIfChanged = false;
    };

    # Usuário — configuração editável e compatibilidade com aplicativos X11.
    homeManager.niri =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      {
        # Edite o KDL no repositório: o link permite recarga sem rebuild.
        xdg.configFile."niri/config.kdl".source =
          config.lib.file.mkOutOfStoreSymlink "${config.revachol.configDirectory}/modules/desktop/_niri/config.kdl";
        # O host pode fornecer ajustes de monitor sem duplicar o KDL principal.
        xdg.configFile."niri/host.kdl".text = lib.mkDefault "";

        home.packages = [ pkgs.xwayland-satellite ];
      };
  };
}
