{ ... }:
{
  flake.modules.homeManager.study =
    { config, pkgs, ... }:
    let
      colors = config.lib.stylix.colors;
    in
    {
      # Leitor de documentos.
      programs.sioyek = {
        enable = true;
        package = pkgs.sioyek;
      };

      # Aplicativos de estudo e suas integrações existentes.
      home.packages = with pkgs; [
        (obsidian.overrideAttrs (old: {
          nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ makeWrapper ];
          postFixup = (old.postFixup or "") + ''
            wrapProgram "$out/bin/obsidian" \
              --prefix LD_LIBRARY_PATH : "${
                lib.makeLibraryPath [
                  stdenv.cc.cc.lib
                  fontconfig
                ]
              }"
          '';
        }))
        zed-editor
        siyuan
        speedcrunch
        xournalpp
        anki
        sidemark
        zathura
        quicksand
      ];

      # Sidemark: aparência usando as cores do tema global.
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
}
