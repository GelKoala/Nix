{ ... }:
{
  flake.modules.nixos.amdgpu =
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
          nvtopPackages.amd
        ];
      };

      systemd = {
        packages = [ pkgs.lact ];
        services.lactd.wantedBy = [ "multi-user.target" ];
      };
    };
}
