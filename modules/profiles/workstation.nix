{ config, ... }:
{
  flake.modules = {
    nixos.workstation.imports = with config.flake.modules.nixos; [
      core
      hardware
      storage
      environment
      niri
      appearance
      containers
      gaming
    ];

    homeManager.workstation.imports = with config.flake.modules.homeManager; [
      core
      environment
      niri
      daily-apps
      defaults
      agents
      tools
      containers
      study
      media
    ];
  };
}
