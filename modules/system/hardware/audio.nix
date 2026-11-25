{ ... }:
{
  flake.modules.nixos.audio = {
    # RTKit permite ao áudio obter prioridade de tempo real sem executar como root.
    security.rtkit.enable = true;
    services = {
      # PipeWire fornece também a compatibilidade com clientes PulseAudio e ALSA.
      pulseaudio.enable = false;
      pipewire = {
        enable = true;
        alsa.enable = true;
        alsa.support32Bit = true;
        pulse.enable = true;
        # Impede clientes PulseAudio de alterar o volume de captura do microfone.
        extraConfig.pipewire-pulse."99-block-source-volume" = {
          "pulse.rules" = [
            {
              matches = [ { } ];
              actions.quirks = [ "block-source-volume" ];
            }
          ];
        };
      };
    };
  };
}
