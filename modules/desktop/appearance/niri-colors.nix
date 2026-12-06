{ ... }:
{
  flake.modules.homeManager.niri =
    { config, ... }:
    let
      colors = config.lib.stylix.colors;
      hex = color: "#${color}";
    in
    {
      xdg.configFile = {
        "niri/stylix.kdl".text = ''
          layout {
              focus-ring {
                  active-color "${hex colors.base0D}"
                  inactive-color "${hex colors.base03}"
                  urgent-color "${hex colors.base08}"
              }
              border {
                  active-color "${hex colors.base0D}"
                  inactive-color "${hex colors.base03}"
                  urgent-color "${hex colors.base08}"
              }
              shadow {
                  color "${hex colors.base00}70"
              }
              tab-indicator {
                  active-color "${hex colors.base0D}"
                  inactive-color "${hex colors.base03}"
                  urgent-color "${hex colors.base08}"
              }
              insert-hint {
                  color "${hex colors.base0D}80"
              }
          }

          overview {
              backdrop-color "${hex colors.base00}"
          }
        '';
      };
    };
}
