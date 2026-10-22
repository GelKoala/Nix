{ ... }:
{
  flake.modules.homeManager.media =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        stremio-linux-shell
        pear-desktop
        spotify
      ];
    };
}
