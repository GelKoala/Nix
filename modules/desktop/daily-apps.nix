{ ... }:
{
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
        (symlinkJoin {
          name = "vesktop";
          paths = [ vesktop ];
          nativeBuildInputs = [ makeWrapper ];
          postBuild = ''wrapProgram $out/bin/vesktop --add-flags "--disable-features=WebRtcAllowInputVolumeAdjustment"'';
        })
        zathura
        jamesdsp
        keepassxc
        quicksand
        innoextract
        unstable.croc
        kdePackages.ark
        protonmail-bridge
        zen-browser
        unstable.vivaldi
      ];

      programs.kitty = {
        enable = true;
        font = {
          name = "JetBrainsMono Nerd Font";
          size = 12;
        };
        settings = {
          confirm_os_window_close = 0;
          window_padding_width = 8;
          background_opacity = "0.90";
        };
      };

      xdg.configFile."vivaldi-flags.conf".text = ''
        --ozone-platform-hint=auto
        --enable-features=UseOzonePlatform,WaylandWindowDecorations,VaapiVideoDecodeLinuxGL
        --password-store=kwallet6
      '';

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
