{ config, ... }:
let
  md = config.flake.modules.nixos;
  hm = config.flake.modules.homeManager;
in
{
  flake.modules = {
    # Sistema: base compartilhada pelas máquinas com ambiente gráfico.
    nixos.desktop-base =
      { config, ... }:
      {
        imports = [
          md.personalbase
          md.audio
          md.devices
          md.storage
          md.applications
          md.appearance
          md.regreet
        ];
        home-manager.sharedModules = [ hm.desktop-base ];

        networking.networkmanager.enable = true;
        users.users.${config.revachol.user.username}.extraGroups = [ "networkmanager" ];
        services.gnome.gnome-keyring.enable = true;
        programs.dconf.enable = true;
        programs.xfconf.enable = true;
      };

    # Usuário: tema, aplicativos de mídia e diretórios pessoais.
    homeManager.desktop-base = {
      imports = [
        hm.appearance
        hm.media
      ];
      xdg.userDirs = {
        enable = true;
        createDirectories = true;
        setSessionVariables = true;
      };
    };
  };
}
