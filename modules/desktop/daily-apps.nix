{ ... }:
{
  flake.modules.nixos.daily-apps.programs.appimage = {
    enable = true;
    binfmt = true;
  };

  flake.modules.homeManager.daily-apps =
    { config, pkgs, ... }:
    let
      colors = config.lib.stylix.colors;
    in
    {
      home.packages = with pkgs; [
        _7zz
        unar
        foot
        hello
        qimgv
        sidemark
        unzip
        thunar
        fluxer
        (symlinkJoin {
          name = "vesktop";
          paths = [ vesktop ];
          nativeBuildInputs = [ makeWrapper ];
          postBuild = ''wrapProgram $out/bin/vesktop --add-flags "--disable-features=WebRtcAllowInputVolumeAdjustment"'';
        })
        zathura
        gearlever
        jamesdsp
        keepassxc
        quicksand
        innoextract
        opentabletdriver
        croc
        kdePackages.ark
        protonmail-bridge
        zen-browser
        vivaldi
      ];

      programs.kitty = {
        enable = true;
        font = {
          name = "Fira-code";
          size = 14;
        };
        settings = {
          confirm_os_window_close = 0;
          window_padding_width = 8;
          background_opacity = "1";
        };
      };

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
