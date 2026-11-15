# Vesktop: instalação com a preferência de volume do microfone.
{ ... }:
{
  flake.modules.homeManager.applications =
    { pkgs, ... }:
    {
      # Impede que o WebRTC ajuste automaticamente o volume de entrada.
      home.packages = [
        (pkgs.symlinkJoin {
          name = "vesktop";
          paths = [ pkgs.vesktop ];
          nativeBuildInputs = [ pkgs.makeWrapper ];
          postBuild = ''wrapProgram $out/bin/vesktop --add-flags "--disable-features=WebRtcAllowInputVolumeAdjustment"'';
        })
      ];
    };
}
