{ ... }:
{
  flake.modules.nixos.desktop-peripherals =
    { pkgs, ... }:
    {
      hardware.opentabletdriver.enable = true;
      systemd.user.services.opentabletdriver.after = [ "graphical-session.target" ];

      services.udev.packages = [
        (pkgs.writeTextFile {
          name = "delux-m900mini-pro-udev-rules";
          destination = "/lib/udev/rules.d/60-delux-m900mini-pro.rules";
          text = ''
            KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="1d57", ATTRS{idProduct}=="fa65", MODE="0660", TAG+="uaccess"
          '';
        })
      ];
    };
}
