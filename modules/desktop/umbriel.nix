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
            accent_primary = "${colors.base0D}"
            background = "${colors.base00}"
            backdrop = "${colors.base00}"
            text_primary = "${colors.base05}"
            insert_hint = "${colors.base0D}80"
            shadow = "${colors.base00}70"

            [colors.border]
            focused = "${colors.base0D}"
            unfocused = "${colors.base03}"

            [colors.tab_bar]
            active = "${colors.base0D}"
            active_unfocused = "${colors.base03}"
            urgent = "${colors.base08}"

            [colors.overview]
            background_tint = "${colors.base00}30"
          '';
        };
      };
  };
}
