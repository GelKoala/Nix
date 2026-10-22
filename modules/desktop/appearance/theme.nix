{ inputs, ... }:
{
  flake.modules = {
    nixos.appearance =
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
        imports = [ inputs.stylix.nixosModules.stylix ];

        options.revachol.appearance = {
          theme = lib.mkOption {
            type = lib.types.enum themes;
            default = "min-dark";
            description = "Tema Base16 compartilhado pelo desktop.";
          };
        };

        config = {
          home-manager.sharedModules = [ { revachol.appearance.themeName = cfg.theme; } ];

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
            targets.chromium.enable = false;
            targets.regreet.image.enable = false;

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

    homeManager.appearance =
      { config, lib, ... }:
      {
        options.revachol.appearance.themeName = lib.mkOption {
          type = lib.types.str;
          description = "Nome da paleta compartilhada com o tema do sistema.";
        };

        config = {
          home.file."${config.home.homeDirectory}/.gtkrc-2.0".force = lib.mkForce true;
          xdg.configFile."fontconfig/conf.d/10-hm-fonts.conf".force = true;
          stylix.targets = {
            firefox.enable = false;
            qt.platform = "qtct";
            zen-browser.enable = false;
          };
        };
      };
  };
}
