{ ... }:
{
  flake.modules.nixos.appearance =
    { config, lib, ... }:
    let
      cfg = config.revachol.appearance;
      user = config.revachol.user;
      colors = config.lib.stylix.colors;
      hex = color: "#${color}";
      noctaliaPalette = {
        dark = {
          mPrimary = hex colors.base0D;
          mOnPrimary = hex colors.base00;
          mSecondary = hex colors.base0B;
          mOnSecondary = hex colors.base00;
          mTertiary = hex colors.base08;
          mOnTertiary = hex colors.base00;
          mError = hex colors.base08;
          mOnError = hex colors.base00;
          mSurface = hex colors.base00;
          mOnSurface = hex colors.base05;
          mSurfaceVariant = hex colors.base01;
          mOnSurfaceVariant = hex colors.base04;
          mOutline = hex colors.base03;
          mShadow = hex colors.base00;
          mHover = hex colors.base02;
          mOnHover = hex colors.base05;

          terminal = {
            background = hex colors.base00;
            foreground = hex colors.base05;
            cursor = hex colors.base05;
            cursorText = hex colors.base00;
            selectionBg = hex colors.base02;
            selectionFg = hex colors.base05;

            normal = {
              black = hex colors.base00;
              red = hex colors.base08;
              green = hex colors.base0B;
              yellow = hex colors.base0A;
              blue = hex colors.base0D;
              magenta = hex colors.base0E;
              cyan = hex colors.base0C;
              white = hex colors.base05;
            };

            bright = {
              black = hex colors.base03;
              red = hex colors.base08;
              green = hex colors.base0B;
              yellow = hex colors.base0A;
              blue = hex colors.base0D;
              magenta = hex colors.base0E;
              cyan = hex colors.base0C;
              white = hex colors.base07;
            };
          };
        };
      };
    in
    {
      home-manager.users.${user.username} = {
        programs.noctalia.settings.theme = lib.mkForce {
          mode = "dark";
          source = "custom";
          custom_palette = cfg.theme;
          pure_black_dark = true;
        };
        xdg.configFile."noctalia/palettes/${cfg.theme}.json".text = builtins.toJSON noctaliaPalette;
      };
    };
}
