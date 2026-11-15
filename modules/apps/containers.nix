{ ... }:
{
  # Sistema: engine reutilizável também em servidores sem Home Manager.
  flake.modules.nixos.containers = {
    virtualisation.podman.enable = true;
    virtualisation.containers.registries.settings.unqualified-search-registries = [ "docker.io" ];
  };

  # Usuário: clientes e interface gráfica, selecionados no host pessoal.
  flake.modules.homeManager.containers =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        docker
        lazydocker
        podman
        podman-compose
        podman-desktop
        kubectl
      ];
    };
}
