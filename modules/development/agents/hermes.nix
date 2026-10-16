{ ... }:
{
  flake.modules.homeManager.hermes =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.hermes-agent ];
    };
}
