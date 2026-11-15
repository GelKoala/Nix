{ config, inputs, ... }:
let
  inventory = config.revachol.inventory;
  host = inventory.hosts.desktop;
  user = inventory.user;
  modules = config.flake.modules;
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
      modules.nixos.workstation
      modules.nixos.boot-uefi
      modules.nixos.amdgpu
      modules.nixos.desktop-peripherals
      modules.nixos.niri
      modules.nixos.umbriel
      modules.nixos.plasma
      modules.nixos.development
      modules.nixos.gaming
      modules.nixos.backups
      ({ pkgs, ... }: {
        fileSystems."/storage" = {
          device = "/dev/disk/by-uuid/363af083-f816-44d5-95a6-f098aef4d67c";
          fsType = "btrfs";
          options = [
            "defaults"
            "nofail"
          ];
        };

        nixpkgs.hostPlatform = host.system;
        boot.kernelPackages = pkgs.linuxPackages_zen;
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
          imports = [ modules.homeManager.study ];
          home.stateVersion = "25.11";
          revachol.study.directory = "/storage/Estudo/Revachol/2. Estudo/Aprendizado";

          xdg.configFile."niri/host.kdl".text = builtins.readFile ./_desktop/niri.kdl;
          programs.noctalia.settings = builtins.fromTOML (builtins.readFile ./_desktop/noctalia.toml);
        };
      })
    ];
  };
}
