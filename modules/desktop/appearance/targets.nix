{ ... }:
{
  flake.modules.nixos.appearance =
    { config, lib, ... }:
    let
      user = config.revachol.user;
    in
    {
      stylix.targets.chromium.enable = false;

      home-manager.users.${user.username} = {
        home.file."/home/${user.username}/.gtkrc-2.0".force = lib.mkForce true;
        xdg.configFile."fontconfig/conf.d/10-hm-fonts.conf".force = true;

        stylix.targets = {
          firefox.enable = false;
          # The palette and shell settings are managed explicitly in this feature.
          noctalia.enable = false;
          kitty = {
            fonts.enable = false;
            opacity.enable = false;
          };
          qt.platform = "qtct";
          zen-browser.enable = false;
        };
      };
    };
}
