{ ... }:
{
  flake.modules.homeManager.agents =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        hermes-agent
        opencode
        pi-coding-agent
      ];
    };
}
