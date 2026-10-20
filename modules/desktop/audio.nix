{ ... }:
{
  flake.modules.nixos.audio = {
    security.rtkit.enable = true;
    services = {
      pulseaudio.enable = false;
      pipewire = {
        enable = true;
        alsa.enable = true;
        alsa.support32Bit = true;
        pulse.enable = true;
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
