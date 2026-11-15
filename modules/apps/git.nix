{ ... }:
{
  flake.modules.homeManager.personalbase =
    { config, pkgs, ... }:
    {
      home.packages = [ pkgs.git-lfs ];

      programs.git = {
        enable = true;
        lfs = {
          enable = true;
          # Match GitHub Desktop's filters so its LFS setup needs no writes.
          package = null;
        };
        settings.user = config.revachol.user.git;
      };
    };
}
