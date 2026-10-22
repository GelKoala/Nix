{ config, ... }:
{
  flake.modules = {
    nixos.workstation.imports = with config.flake.modules.nixos; [
      base
      audio
      devices
      storage
      desktop
      applications
      appearance
      regreet
    ];

    nixos.workstation.home-manager.sharedModules = [ config.flake.modules.homeManager.workstation ];

    homeManager.workstation.imports = with config.flake.modules.homeManager; [
      desktop
      appearance
      media
    ];
  };
}
