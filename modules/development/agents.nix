{ config, ... }:
{
  flake.modules.homeManager.agents = { pkgs, ... }: {
    imports = [ config.flake.modules.homeManager.pi ];
    home.packages = with pkgs; [
      hermes-agent
      opencode
      codex
    ];
  };
}
