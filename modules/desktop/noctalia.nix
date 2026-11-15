{ config, inputs, ... }:
{
  flake.modules = {
    nixos.noctalia =
      { pkgs, ... }:
      {
        # Both compositor modules import this deferred module.
        key = "revachol/noctalia/nixos";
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
        key = "revachol/noctalia/home-manager";
        imports = [ inputs.noctalia.homeModules.default ];

        programs.noctalia = {
          enable = true;
          systemd.enable = false;
          package = inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default;
        };
      };
  };
}
