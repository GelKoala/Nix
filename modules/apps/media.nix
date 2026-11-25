{ ... }:
{
  flake.modules.homeManager.media =
    { pkgs, ... }:
    {
      # Aplicativos de streaming de vídeo e música instalados no perfil do usuário.
      home.packages = with pkgs; [
        stremio-linux-shell
        pear-desktop
        spotify
      ];
    };
}
