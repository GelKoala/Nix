{ ... }:
{
  flake.modules.nixos.hardware =
    { pkgs, ... }:
    {
      boot = {
        initrd.kernelModules = [ "amdgpu" ];
        kernelParams = [ "amdgpu.ppfeaturemask=0xffffffff" ];
      };

      hardware.graphics = {
        enable = true;
        enable32Bit = true;
        extraPackages = with pkgs; [ rocmPackages.clr.icd ];
      };

      environment = {
        variables.AMD_VULKAN_ICD = "RADV";
        systemPackages = with pkgs; [
          amdgpu_top
          radeontop
          lact
          clinfo
        ];
      };

      services.udev.packages = [
        (pkgs.writeTextFile {
          name = "delux-m900mini-pro-udev-rules";
          destination = "/lib/udev/rules.d/60-delux-m900mini-pro.rules";
          text = ''
            KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="1d57", ATTRS{idProduct}=="fa65", MODE="0660", TAG+="uaccess"
          '';
        })
      ];

      systemd = {
        packages = [ pkgs.lact ];
        services.lactd.wantedBy = [ "multi-user.target" ];
      };
    };
}
