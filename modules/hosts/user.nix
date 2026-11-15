{ ... }:
{
  revachol.inventory.user = {
    username = "gelkola";
    name = "GelKola";

    git = {
      name = "GelKoala";
      email = "GelKola@proton.me";
    };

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
