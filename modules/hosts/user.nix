{ ... }:
{
  revachol.inventory.user = {
    # Identidade compartilhada pelas máquinas pessoais.
    username = "gelkola";
    name = "GelKola";

    git = {
      name = "GelKoala";
      email = "GelKola@proton.me";
    };

    # Aplicativos padrão para os atalhos e as associações de arquivos.
    # package: nome no nixpkgs; desktop: entrada .desktop fornecida pelo aplicativo.
    # A instalação e as preferências de cada app continuam em modules/apps.
    apps = {
      browser = {
        package = "vivaldi";
        desktop = "vivaldi-stable.desktop";
      };
      fileManager = {
        package = "dolphin";
        desktop = "org.kde.dolphin.desktop";
      };
      pdf = {
        package = "vivaldi";
        desktop = "vivaldi-stable.desktop";
      };
      imageViewer = {
        package = "qimgv";
        desktop = "qimgv.desktop";
      };
      musicPlayer = {
        package = "pear-desktop";
        # O pacote ainda fornece a entrada com o identificador do YouTube Music.
        desktop = "com.github.th-ch.youtube-music.desktop";
      };
      terminal = {
        package = "kitty";
        desktop = "kitty.desktop";
      };
    };
  };
}
