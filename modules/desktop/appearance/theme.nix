{ inputs, ... }:
{
  flake.modules = {
    # Sistema: paleta, fontes e cursor compartilhados com o Home Manager pelo Stylix.
    nixos.appearance =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        cfg = config.revachol.appearance;
        # Os nomes dos arquivos são as escolhas válidas de revachol.appearance.theme.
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
            default = "darkthrone";
            description = "Paleta Base16 compartilhada, pelo nome do YAML em appearance/_themes, sem a extensão. Cada host pode sobrescrever o padrão.";
          };
        };

        config = {
          # Repassa o nome para a paleta do Noctalia; não é uma segunda escolha de tema.
          home-manager.sharedModules = [ { revachol.appearance.themeName = cfg.theme; } ];

          # Fontes adicionais disponíveis nos aplicativos, além das famílias padrão abaixo.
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
            # Cores: todas as integrações habilitadas partem desta paleta.
            polarity = "dark";
            base16Scheme = themesDirectory + "/${cfg.theme}.yaml";

            # Exceções existentes: sem tema Chromium nem imagem no ReGreet.
            targets.chromium.enable = false;
            targets.regreet.image.enable = false;

            # Cursor e tipografia são escolhas independentes da troca de paleta.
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

    # Usuário: integração com GTK/Qt e exceções dos aplicativos.
    homeManager.appearance =
      { lib, ... }:
      {
        options.revachol.appearance.themeName = lib.mkOption {
          type = lib.types.str;
          description = "Nome recebido do tema do sistema para gerar a paleta do Noctalia; a escolha fica no host.";
        };

        config = {
          # GTK 2: permite substituir uma configuração local pela gerada pelo Home Manager.
          gtk.gtk2.force = true;

          # Fontconfig: preserva o arquivo declarativo se outra ferramenta o recriar.
          xdg.configFile."fontconfig/conf.d/10-hm-fonts.conf".force = true;

          stylix.targets = {
            # O launcher configurado usa Noctalia; o Rofi não está habilitado.
            rofi.enable = false;

            # Qt: mantém qtct/Kvantum para aplicar a aparência do Stylix.
            qt.platform = "qtct";

            # Navegadores que mantêm sua própria aparência.
            firefox.enable = false;
            zen-browser.enable = false;
          };
        };
      };
  };
}
