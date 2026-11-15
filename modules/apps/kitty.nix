# Kitty: comportamento e aparência do terminal no mesmo lugar.
{ ... }:
{
  flake.modules.homeManager.applications = {
    # Habilitar o módulo também instala o Kitty.
    programs.kitty = {
      enable = true;
      settings = {
        # Comportamento.
        confirm_os_window_close = 0;

        # Aparência.
        window_padding_width = 8;
        background_opacity = "1";
      };
      font = {
        name = "Spectral";
        size = 14;
      };
    };

    # O Stylix fornece as cores; fonte e opacidade usam as escolhas acima.
    stylix.targets.kitty = {
      fonts.enable = false;
      opacity.enable = false;
    };
  };
}
