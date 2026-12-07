# Luciole: gerenciador de arquivos com lixeira e acesso a pastas remotas.
{ inputs, ... }:
{
  flake.modules.nixos.applications.services.gvfs.enable = true;

  flake.modules.homeManager.applications =
    { config, ... }:
    {
      imports = [ inputs.luciole.homeModules.default ];
      programs.luciole.enable = true;

      # Prioriza o Luciole em ações como "Mostrar na pasta" dos navegadores.
      xdg.dataFile."dbus-1/services/org.freedesktop.FileManager1.service".source =
        "${config.programs.luciole.package}/share/dbus-1/services/dev.noctalia.luciole.FileManager1.service";
    };
}
