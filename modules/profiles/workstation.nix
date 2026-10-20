{ config, ... }:
{
  flake.modules = {
    nixos.workstation.imports = with config.flake.modules.nixos; [
      core
      boot
      nix
      shell
      hardware
      storage
      session
      audio
      devices
      daily-apps
      niri
      appearance
      containers
      gaming
    ];

    homeManager.workstation.imports = with config.flake.modules.homeManager; [
      core
      session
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
