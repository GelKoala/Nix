{ config, ... }:
let
  homeModule = config.flake.modules.homeManager.umbriel;
  noctaliaModule = config.flake.modules.nixos.noctalia;
in
{
  flake.modules = {
    # Sistema — sessão e portal fornecidos pelo módulo nativo do NixOS.
    nixos.umbriel =
      { lib, ... }:
      {
        imports = [ noctaliaModule ];
        programs.umbriel.enable = true;
        programs.xwayland.enable = lib.mkDefault true;
        home-manager.sharedModules = [ homeModule ];

        # Preserva a sessão ativa durante rebuilds, assim como no Niri.
        systemd.user.services.umbriel = {
          stopIfChanged = false;
        };
      };

    # Usuário — TOML editável diretamente no repositório.
    homeManager.umbriel =
      { config, ... }:
      let
        inherit (config.stylix) cursor fonts;
        colors = config.lib.stylix.colors.withHashtag;
        desktopFont = "${fonts.sansSerif.name} ${toString fonts.sizes.desktop}";
        # Papéis que compartilham uma cor no Umbriel usam a mesma cor Base16.
        background = colors.base00;
        surface = colors.base01;
        raisedSurface = colors.base03;
        mutedText = colors.base04;
        text = colors.base05;
        danger = colors.base08;
        warning = colors.base0A;
        accent = colors.base0D;
      in
      {
        xdg.configFile = {
          "umbriel/config.toml".source =
            config.lib.file.mkOutOfStoreSymlink "${config.revachol.configDirectory}/modules/desktop/_umbriel/config.toml";

          "umbriel/stylix.toml".text = ''
            [input.cursor]
            theme = "${cursor.name}"
            size = ${toString cursor.size}

            [appearance.title_bar]
            font = "${desktopFont}"

            [appearance.tab_bar]
            font = "${desktopFont}"

            [colors]
            accent_primary = "${accent}"
            accent_secondary = "${warning}"
            background = "${background}"
            backdrop = "${background}"
            text_primary = "${text}"
            text_muted = "${mutedText}"
            warning = "${warning}"
            error = "${danger}"
            insert_hint = "${accent}80"
            shadow = "${background}70"

            [colors.border]
            focused = "${accent}"
            unfocused = "${raisedSurface}"
            outer = "${surface}"

            [colors.tab_bar]
            background = "${surface}"
            text = "${mutedText}"
            active = "${accent}"
            active_text = "${background}"
            active_unfocused = "${raisedSurface}"
            active_unfocused_text = "${text}"
            urgent = "${danger}"
            urgent_text = "${background}"

            [colors.title_bar]
            background = "${raisedSurface}"
            background_unfocused = "${surface}"
            text = "${text}"
            text_unfocused = "${mutedText}"
            close = "${danger}"
            close_glyph = "${background}"
            close_glyph_hover = "${background}"
            maximize = "${accent}"
            maximize_glyph = "${background}"
            maximize_glyph_hover = "${background}"
            minimize = "${warning}"
            minimize_glyph = "${background}"
            minimize_glyph_hover = "${background}"

            [colors.overview]
            background_tint = "${background}30"
            workspace_background = "${background}44"
            badge = "${accent}"
          '';
        };
      };
  };
}
