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

      hardware.opentabletdriver.enable = true;
      # Both Niri and Plasma must publish their session environment before OTD starts.
      systemd.user.services.opentabletdriver.after = [ "graphical-session.target" ];
      services = {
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
