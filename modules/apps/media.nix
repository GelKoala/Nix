{ ... }:
{
  flake.modules.homeManager.media =
    { pkgs, ... }:
    {
      # Reprodutor local e aplicativos de streaming.
      home.packages = with pkgs; [
        mpv
        stremio-linux-shell
        pear-desktop
      ];
    };
}
