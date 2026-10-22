{ ... }:
{
  flake.modules.homeManager = {
    applications = {
      programs.kitty = {
        font = {
          name = "Spectral";
          size = 14;
        };
        settings = {
          window_padding_width = 8;
          background_opacity = "1";
        };
      };

      stylix.targets.kitty = {
        fonts.enable = false;
        opacity.enable = false;
      };
    };

    study =
      { config, ... }:
      let
        colors = config.lib.stylix.colors;
      in
      {
        xdg.configFile."sidemark/theme.toml".text = ''
          background = "#${colors.base00}"
          foreground = "#${colors.base05}"
          accent = "#${colors.base0D}"
          color1 = "#${colors.base08}"
          color3 = "#${colors.base0A}"
          color6 = "#${colors.base0C}"
          color8 = "#${colors.base03}"
        '';
      };

    gaming =
      { lib, ... }:
      {
        programs.mangohud.settings = {
          position = "top-left";
          font_size = lib.mkForce 20;
          background_alpha = lib.mkForce 0.75;
          round_corners = 8;
          table_columns = 3;
        };
      };
  };
}
