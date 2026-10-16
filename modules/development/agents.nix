{ config, ... }:
{
  flake.modules.homeManager.agents.imports = with config.flake.modules.homeManager; [
    pi
    hermes
    opencode
  ];
}
