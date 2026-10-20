{ inputs, ... }:
{
  flake.modules.nixos.gaming =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      user = config.revachol.user;
      mangoHudReportDirectory = "/home/${user.username}/Relatorios/MangoHud";
    in
    {
      hardware.graphics = {
        enable = true;
        enable32Bit = true;
        extraPackages = [
          inputs.nix-gaming.packages.${pkgs.stdenv.hostPlatform.system}.low-latency-layer
          inputs.nix-gaming.packages.${pkgs.stdenv.hostPlatform.system}.dxvk-nvapi-vkreflex-layer
        ];
      };
      boot = {
        kernelModules = [ "ntsync" ];
        kernel.sysctl = {
          "vm.max_map_count" = 1048576;
        };
      };
      programs = {
        steam = {
          enable = true;
          gamescopeSession.enable = true;
          extraCompatPackages = with pkgs; [ proton-ge-bin ];
        };
        gamemode.enable = true;
      };

      home-manager.users.${user.username}.programs.mangohud = {
        enable = true;
        settings = {
          # Identificacao e contexto da sessao.
          custom_text_center = "DESEMPENHO";
          engine_version = true;
          engine_short_names = true;
          wine = true;
          vulkan_driver = true;
          gamemode = true;
          present_mode = true;
          resolution = true;
          refresh_rate = true;

          # GPU: modelo, carga, temperatura, clocks, memoria e energia.
          gpu_text = "GPU";
          gpu_name = true;
          gpu_stats = true;
          gpu_temp = true;
          gpu_junction_temp = true;
          gpu_core_clock = true;
          gpu_mem_clock = true;
          gpu_power = true;
          gpu_fan = true;
          vram = true;

          # CPU e memoria do sistema.
          cpu_text = "CPU";
          cpu_stats = true;
          cpu_temp = true;
          cpu_mhz = true;
          cpu_power = true;
          ram = true;

          # Fluidez e estabilidade dos quadros.
          fps_text = "FPS";
          fps = true;
          frametime = true;
          frame_timing = true;
          fps_metrics = [
            "avg"
            "0.01"
          ];
          throttling_status = true;

          # Aparencia legivel sem ocupar uma parte excessiva da tela.
          position = "top-left";
          font_size = lib.mkForce 20;
          background_alpha = lib.mkForce 0.75;
          round_corners = 8;
          table_columns = 3;

          # Shift esquerdo + F2 inicia/encerra a captura do relatorio.
          toggle_logging = "Shift_L+F2";
          log_interval = 100;
          log_versioning = true;
          benchmark_percentiles = [
            97
            "AVG"
            1
            "0.1"
          ];
          output_folder = mangoHudReportDirectory;
          permit_upload = false;
        };
      };

      systemd.tmpfiles.rules = [
        "d ${mangoHudReportDirectory} 0755 ${user.username} users - -"
      ];

      environment.systemPackages = with pkgs; [
        protonup-qt
        heroic
        gamescope
        vulkan-tools
        mesa-demos
        hydralauncher
        steamtinkerlaunch
        prismlauncher
        osu-lazer
        protontricks
        wine
        mission-center
        htop
        liborbispkg-pkgtool
      ];
    };
}
