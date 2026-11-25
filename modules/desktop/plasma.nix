{ config, ... }:
let
  homeModule = config.flake.modules.homeManager.plasma;
in
{
  flake.modules = {
    # Sistema — sessão Plasma e integração com os serviços do desktop.
    nixos.plasma =
      { pkgs, ... }:
      {
        home-manager.sharedModules = [ homeModule ];
        environment.systemPackages = with pkgs.kdePackages; [
          akonadi
          kdepim-runtime
        ];

        services = {
          xserver.enable = true;
          desktopManager.plasma6.enable = true;
        };
        # Mantém os dois componentes acima sem instalar toda a suíte KDE PIM.
        programs.kde-pim.enable = false;

        # Aguarda o ambiente gráfico do Plasma antes de iniciar o indexador.
        # Apenas ordena a inicialização; não inicia o Plasma na sessão Niri.
        systemd.user.services.kde-baloo = {
          overrideStrategy = "asDropin";
          after = [ "plasma-core.target" ];
        };

        # Desativa a coleta de relatórios pendentes pelo DrKonqi para todos os
        # usuários deste host. Os demais serviços de relatórios ficam preservados.
        systemd.user.services.drkonqi-coredump-pickup.enable = false;

        # Integração entre sessões — usa GNOME Keyring também no portal Secret.
        xdg.portal.config.kde = {
          default = [ "kde" ];
          "org.freedesktop.impl.portal.Settings" = [
            "kde"
            "gtk"
          ];
          "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
        };
      };

    # Usuário — aplicativos KDE e preferências do chaveiro.
    homeManager.plasma =
      { pkgs, ... }:
      {
        home.packages = with pkgs.kdePackages; [
          kate
          kdf
        ];

        # Deixa o serviço org.freedesktop.secrets com o GNOME Keyring nas sessões.
        qt.kde.settings.kwalletrc."org.freedesktop.secrets".apiEnabled = false;
      };
  };
}
