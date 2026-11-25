{ config, ... }:
let
  homeModule = config.flake.modules.homeManager.umbriel;
in
{
  flake.modules = {
    # Sistema — sessão e portal fornecidos pelo módulo nativo do NixOS.
    nixos.umbriel =
      { ... }:
      {
        programs.umbriel.enable = true;
        home-manager.sharedModules = [ homeModule ];

        # Preserva a sessão ativa durante rebuilds, assim como no Niri.
        systemd.user.services.umbriel = {
          stopIfChanged = false;
        };
      };

    # Usuário — TOML editável diretamente no repositório.
    homeManager.umbriel =
      { config, ... }:
      {
        # Opções com recarga dispensam rebuild; autostart exige nova sessão.
        # O atalho do Noctalia neste TOML depende de ele já estar rodando.
        xdg.configFile."umbriel/config.toml".source =
          config.lib.file.mkOutOfStoreSymlink "${config.revachol.configDirectory}/modules/desktop/_umbriel/config-v2.toml";
      };
  };
}
