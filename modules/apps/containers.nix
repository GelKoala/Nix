{ config, ... }:
{
  flake.modules.nixos.containers = {
    home-manager.sharedModules = [ config.flake.modules.homeManager.containers ];
    virtualisation.podman.enable = true;
    virtualisation.containers.registries.settings.unqualified-search-registries = [ "docker.io" ];
  };

  flake.modules.homeManager.containers =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        docker
        lazydocker
        podman
        podman-compose
        kubectl
      ];
    };
}
