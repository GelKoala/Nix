{ ... }:
{
  flake.modules.nixos.devices =
    { config, ... }:
    {
      hardware = {
        bluetooth.enable = true;
        i2c.enable = true;
      };

      users.users.${config.revachol.user.username}.extraGroups = [ "i2c" ];

      services = {
        xserver.xkb = {
          layout = "br";
          variant = "";
        };
        upower.enable = true;
        power-profiles-daemon.enable = true;
        printing.enable = true;
        libinput = {
          enable = true;
          mouse = {
            accelProfile = "flat";
            accelSpeed = "0";
          };
          touchpad = {
            accelProfile = "flat";
            accelSpeed = "0";
          };
        };
      };
    };
}
