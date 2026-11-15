{ config, inputs, ... }:
{
  flake.modules = {
    nixos.noctalia =
      { pkgs, ... }:
      {
        home-manager.sharedModules = [ config.flake.modules.homeManager.noctalia ];
        environment.sessionVariables.XDG_MENU_PREFIX = "plasma-";

        environment.systemPackages = with pkgs; [
          procps
          playerctl
          wl-clipboard
          cliphist
          brightnessctl
          ddcutil
          pwvucontrol
          pavucontrol
          networkmanagerapplet
          upower
          swaybg
        ];
      };

    homeManager.noctalia =
      { pkgs, ... }:
      {
        imports = [ inputs.noctalia.homeModules.default ];

        programs.noctalia = {
          enable = true;
          systemd.enable = false;
          package = inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default;
        };
      };
  };
}
