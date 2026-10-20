{ config, inputs, ... }:
let
  inventory = config.revachol.inventory;
  host = inventory.hosts.desktop;
  user = inventory.users.${host.user};
in
{
  revachol.inventory.hosts.desktop = {
    flakeName = "desktop";
    system = "x86_64-linux";
    hostname = "gelkola";
    timezone = "America/Sao_Paulo";
    locale = "pt_BR.UTF-8";
    gpu = "amdgpu";
    session = "niri";
    user = "gelkola";
  };

  flake.nixosConfigurations.${host.flakeName} = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      ./_desktop/hardware.nix
      inputs.stylix.nixosModules.stylix
      inputs.home-manager.nixosModules.home-manager
      config.flake.modules.nixos.workstation
      {
        fileSystems."/storage" = {
          device = "/dev/disk/by-uuid/363af083-f816-44d5-95a6-f098aef4d67c";
          fsType = "btrfs";
          options = [
            "defaults"
            "nofail"
          ];
        };

        nixpkgs.hostPlatform = host.system;

        revachol = {
          inherit host user;
        };

        home-manager = {
          useGlobalPkgs = true;
          useUserPackages = true;
          backupFileExtension = "backup";
          users.${user.username} = {
            imports = [ config.flake.modules.homeManager.workstation ];
            revachol.user = user;
          };
        };
      }
    ];
  };
}
