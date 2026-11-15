# JamesDSP: instalação e entrada de inicialização automática.
{ ... }:
{
  flake.modules.homeManager.applications =
    { lib, pkgs, ... }:
    {
      home.packages = [ pkgs.jamesdsp ];

      # Usa a mesma versão instalada acima: a entrada criada pelo próprio app
      # pode reter um caminho de uma geração antiga da Nix store.
      xdg.configFile."autostart/jdsp-gui.desktop".text = ''
        [Desktop Entry]
        Type=Application
        Name=JamesDSP for Linux
        Exec=${lib.getExe pkgs.jamesdsp} --tray
        Icon=jamesdsp
        StartupNotify=false
        Terminal=false
        X-GNOME-Autostart-enabled=true
        X-KDE-autostart-after=panel
        X-KDE-autostart-phase=2
      '';
    };
}
