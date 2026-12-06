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
    # Use o identificador da entrada .desktop instalada pelo aplicativo.
    # A instalação e as preferências de cada app ficam em modules/apps.
    apps = {
      browser = "vivaldi-stable.desktop";
      fileManager = "org.kde.dolphin.desktop";
      pdf = "vivaldi-stable.desktop";
      imageViewer = "qimgv.desktop";
      # O Pear Desktop fornece a entrada com o identificador do YouTube Music.
      musicPlayer = "com.github.th-ch.youtube-music.desktop";
      terminal = "kitty.desktop";
    };
  };
}
