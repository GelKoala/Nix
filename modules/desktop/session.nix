{ ... }:
{
  flake.modules.nixos.desktop =
    { config, ... }:
    {
      networking.networkmanager.enable = true;
      users.users.${config.revachol.user.username}.extraGroups = [ "networkmanager" ];
      services.gnome.gnome-keyring.enable = true;

      programs = {
        dconf.enable = true;
        xfconf.enable = true;
      };
    };
}
