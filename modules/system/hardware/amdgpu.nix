{ ... }:
{
  flake.modules.nixos.amdgpu =
    { pkgs, ... }:
    {
      boot = {
        # Carrega o driver já no initrd e mantém os recursos de ajuste da GPU.
        initrd.kernelModules = [ "amdgpu" ];
        kernelParams = [ "amdgpu.ppfeaturemask=0xffffffff" ];
      };

      hardware.graphics = {
        enable = true;
        enable32Bit = true;
        # Disponibiliza OpenCL pelo ICD do ROCm, além da pilha gráfica Mesa.
        extraPackages = with pkgs; [ rocmPackages.clr.icd ];
      };

      environment = {
        # Seleciona RADV para os consumidores que consultam esta variável.
        variables.AMD_VULKAN_ICD = "RADV";
        # Diagnóstico de uso da GPU e dos dispositivos OpenCL disponíveis.
        systemPackages = with pkgs; [
          amdgpu_top
          radeontop
          clinfo
          nvtopPackages.amd
        ];
      };

      # Serviço de controle e monitoramento da GPU usado pelo LACT.
      services.lact.enable = true;
    };
}
