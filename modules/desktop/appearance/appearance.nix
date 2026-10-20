{ ... }:
{
  flake.modules.nixos.appearance =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.revachol.appearance;
      themesDirectory = ./_themes;
      themeFiles = lib.filterAttrs (name: type: type == "regular" && lib.hasSuffix ".yaml" name) (
        builtins.readDir themesDirectory
      );
      themes = map (lib.removeSuffix ".yaml") (builtins.attrNames themeFiles);
    in
    {
      options.revachol.appearance = {
        theme = lib.mkOption {
          type = lib.types.enum themes;
          default = "min-dark";
          description = "Tema Base16 compartilhado pelo desktop.";
        };
      };

      config = {
        fonts.packages = with pkgs; [
          libron
          fira-code
          jetbrains-mono
          nerd-fonts.jetbrains-mono
          spectral
        ];

        stylix = {
          enable = true;
          autoEnable = true;
          polarity = "dark";
          base16Scheme = themesDirectory + "/${cfg.theme}.yaml";

          cursor = {
            name = "Vanilla-DMZ";
            package = pkgs.vanilla-dmz;
            size = 24;
          };

          fonts = {
            monospace = {
              name = "Fira Code";
              package = pkgs.fira-code;
            };
            sansSerif = {
              name = "Inter";
              package = pkgs.inter;
            };
            serif = {
              name = "Noto Serif";
              package = pkgs.noto-fonts;
            };
            emoji = {
              name = "Noto Color Emoji";
              package = pkgs.noto-fonts-color-emoji;
            };

            sizes = {
              applications = 10;
              desktop = 10;
              popups = 10;
              terminal = 12;
            };
          };
        };
      };
    };
}
