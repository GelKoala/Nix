{ ... }:
{
  flake.modules.homeManager.base =
    { config, ... }:
    {
      programs.git = {
        enable = true;
        settings.user = config.revachol.user.git;
      };
    };
}
