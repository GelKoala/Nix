{ ... }:
{
  flake.modules.homeManager.study =
    { pkgs, ... }:
    {
      programs.sioyek = {
        enable = true;
        package = pkgs.unstable.sioyek;
      };

      home.packages = with pkgs; [
        obsidian
        unstable.zed-editor
        siyuan
        speedcrunch
        xournalpp
        unstable.anki
      ];
    };
}
