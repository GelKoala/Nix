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
          clinfo
          nvtopPackages.amd
        ];
      };

      services.lact.enable = true;
    };
}
