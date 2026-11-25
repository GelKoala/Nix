{ ... }:
{
  flake.modules.homeManager.noctalia =
    { config, ... }:
    let
      themeName = config.revachol.appearance.themeName;
      colors = config.lib.stylix.colors.withHashtag;
    in
    {
      # Integração: usamos as cores do Stylix com o mapeamento abaixo.
      # O alvo automático mudaria cores, fonte e outras preferências do Noctalia.
      stylix.targets.noctalia.enable = false;

      programs.noctalia = {
        # Comportamento e layout do painel e widgets; os ajustes da máquina vêm do host.
        settings = (builtins.fromTOML (builtins.readFile ./_noctalia/settings.toml)) // {
          theme = {
            mode = "dark";
            source = "custom";
            custom_palette = themeName;
            # Mantém os fundos pretos; os demais papéis de cor seguem a paleta.
            pure_black_dark = true;
          };
        };

        # Paleta: o módulo nativo gera noctalia/palettes/<tema>.json.
        # O nome e as cores seguem revachol.appearance.theme, escolhido no host.
        customPalettes.${themeName}.dark = {
          # Interface: destaques, superfícies, texto e estados.
          mPrimary = colors.base0D;
          mOnPrimary = colors.base00;
          mSecondary = colors.base0B;
          mOnSecondary = colors.base00;
          mTertiary = colors.base08;
          mOnTertiary = colors.base00;
          mError = colors.base08;
          mOnError = colors.base00;
          mSurface = colors.base00;
          mOnSurface = colors.base05;
          mSurfaceVariant = colors.base01;
          mOnSurfaceVariant = colors.base04;
          mOutline = colors.base03;
          mShadow = colors.base00;
          mHover = colors.base02;
          mOnHover = colors.base05;

          # Cores de terminal fornecidas pela paleta do Noctalia.
          terminal = {
            background = colors.base00;
            foreground = colors.base05;
            cursor = colors.base05;
            cursorText = colors.base00;
            selectionBg = colors.base02;
            selectionFg = colors.base05;

            normal = {
              black = colors.base00;
              red = colors.base08;
              green = colors.base0B;
              yellow = colors.base0A;
              blue = colors.base0D;
              magenta = colors.base0E;
              cyan = colors.base0C;
              white = colors.base05;
            };

            bright = {
              black = colors.base03;
              red = colors.base08;
              green = colors.base0B;
              yellow = colors.base0A;
              blue = colors.base0D;
              magenta = colors.base0E;
              cyan = colors.base0C;
              white = colors.base07;
            };
          };
        };
      };
    };
}
