{ config, inputs, ... }:
let
  inventory = config.revachol.inventory;
  host = inventory.hosts.desktop;
  user = inventory.user;
  modules = config.flake.modules;
  md = modules.nixos;
  hm = modules.homeManager;
  cachyosKernels = inputs.nix-cachyos-kernel.legacyPackages.${host.system};
in
{
  revachol.inventory.hosts.desktop = {
    flakeName = "desktop";
    system = "x86_64-linux";
    hostname = "gelkola";
    timezone = "America/Sao_Paulo";
    locale = "pt_BR.UTF-8";
  };

  flake.nixosConfigurations.${host.flakeName} = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      ./_desktop/hardware.nix
      # Base gráfica e hardware desta máquina.
      md.desktop-base
      md.boot-uefi
      md.amdgpu
      md.desktop-peripherals

      # Sessões disponíveis no login.
      md.niri
      md.umbriel
      md.plasma

      # Atividades e serviços opcionais.
      md.development
      md.containers
      md.gaming
      md.backups
      ({ lib, ... }: {
        fileSystems."/storage" = {
          device = "/dev/disk/by-uuid/363af083-f816-44d5-95a6-f098aef4d67c";
          fsType = "btrfs";
          options = [
            "defaults"
            "nofail"
          ];
        };

        nixpkgs.hostPlatform = host.system;
        boot.kernelPackages = cachyosKernels.linuxPackages-cachyos-latest;
        specialisation.cachyos-lts.configuration = {
          boot.kernelPackages = lib.mkForce cachyosKernels.linuxPackages-cachyos-lts;
        };
        nix.settings = {
          substituters = [ "https://cache.lantian.pub/lantian" ];
          trusted-public-keys = [ "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=" ];
        };
        services.displayManager.defaultSession = "niri";
        system.stateVersion = "25.11";

        revachol = {
          inherit host user;
          backup = {
            directory = "/storage/Backup/NixOS/${host.flakeName}";
            mountPoint = "/storage";
            extraPaths = [
              "/storage/Estudo"
              "/storage/Projetos"
            ];
          };
        };

        home-manager.users.${user.username} = {
          imports = [
            hm.containers
            hm.study
            hm.pi
          ];
          home.stateVersion = "25.11";
          revachol.pi.directory = "/storage/Estudo/Revachol/2. Estudo/Aprendizado";

          xdg.configFile."niri/host.kdl".text = builtins.readFile ./_desktop/niri.kdl;
          programs.noctalia.settings = builtins.fromTOML (builtins.readFile ./_desktop/noctalia.toml);
        };
      })
    ];
  };
}
