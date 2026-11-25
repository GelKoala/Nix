{ ... }:
{
  # Sistema: engine reutilizável também em servidores sem Home Manager.
  flake.modules.nixos.containers = {
    virtualisation.podman.enable = true;
    # Imagens sem registro explícito são procuradas no Docker Hub.
    virtualisation.containers.registries.settings.unqualified-search-registries = [ "docker.io" ];
  };

  # Usuário: clientes e interface gráfica, selecionados no host pessoal.
  flake.modules.homeManager.containers =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        # Mantém os clientes Docker e Podman; o serviço habilitado acima é Podman.
        docker
        lazydocker
        podman
        podman-compose
        podman-desktop
        kubectl
      ];
    };
}
