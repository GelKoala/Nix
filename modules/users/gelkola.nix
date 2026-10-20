{ ... }:
{
  revachol.inventory.users.gelkola = {
    username = "gelkola";
    name = "GelKola";

    apps = {
      browser = {
        package = "vivaldi";
        desktop = "vivaldi.desktop";
      };
      fileManager = {
        package = "dolphin";
        desktop = "org.kde.dolphin.desktop";
      };
      pdf = {
        package = "vivaldi";
        desktop = "vivaldi.desktop";
      };
      imageViewer = {
        package = "qimgv";
        desktop = "qimgv.desktop";
      };
      musicPlayer = {
        package = "pear-desktop";
        desktop = "pear-desktop.desktop";
      };
      terminal = {
        package = "kitty";
        desktop = "kitty.desktop";
      };
    };
  };
}
