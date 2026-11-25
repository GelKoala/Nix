# Vesktop: instalação com a preferência de volume do microfone.
{ ... }:
{
  flake.modules.homeManager.applications =
    { pkgs, ... }:
    {
      # Impede que o WebRTC ajuste automaticamente o volume de entrada.
      # O módulo Home Manager fixado no lock não oferece commandLineArgs.
      # Este wrapper só acrescenta o argumento; a versão continua vindo do nixpkgs.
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
