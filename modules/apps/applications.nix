# Integração dos aplicativos pessoais com o sistema.
{ config, ... }:
{
  flake.modules.nixos.applications = {
    # Seleciona as contribuições Home Manager dos arquivos desta área.
    home-manager.sharedModules = [ config.flake.modules.homeManager.applications ];

    # O reconhecimento de AppImages pertence ao sistema, não ao usuário.
    programs.appimage = {
      enable = true;
      binfmt = true;
    };
  };
}
