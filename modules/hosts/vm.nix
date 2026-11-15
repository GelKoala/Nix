{ config, inputs, lib, ... }:
let
  host = config.revachol.inventory.hosts.vm;
  modules = config.flake.modules;
  vm = config.flake.nixosConfigurations.${host.flakeName};
in
{
  revachol.inventory.hosts.vm = {
    flakeName = "vm";
    system = "x86_64-linux";
    hostname = "revachol-vm";
    timezone = "America/Sao_Paulo";
    locale = "pt_BR.UTF-8";
  };

  flake.nixosConfigurations.${host.flakeName} = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      modules.nixos.serverbase
      # Only this host gets QEMU hardware and convenient local console access.
      "${inputs.nixpkgs}/nixos/modules/virtualisation/qemu-vm.nix"
      {
        nixpkgs.hostPlatform = host.system;
        system.stateVersion = "25.11";
        revachol.host = host;

        virtualisation = {
          graphics = false;
          memorySize = 2048;
          cores = 2;
          diskSize = 16384;
          # Keep locally built store paths on the persistent guest disk.
          writableStoreUseTmpfs = false;
          forwardPorts = [ ];
        };

        users.users.vmadmin = {
          isNormalUser = true;
          description = "Administrador do laboratório virtual";
          extraGroups = [ "wheel" ];
        };
        services.getty.autologinUser = "vmadmin";
        security.sudo.wheelNeedsPassword = false;
      }
    ];
  };

  perSystem = { pkgs, system, ... }: lib.optionalAttrs (system == host.system) {
    apps.vm = {
      type = "app";
      meta.description = "Inicia o laboratório do servidor com disco persistente";
      program = lib.getExe (pkgs.writeShellApplication {
        name = "revachol-vm";
        runtimeInputs = [ pkgs.coreutils ];
        text = ''
          umask 077
          if [[ -z "''${NIX_DISK_IMAGE:-}" ]]; then
            vm_state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/revachol/vm"
            mkdir -p "$vm_state_dir"
            export NIX_DISK_IMAGE="$vm_state_dir/server.qcow2"
          fi
          exec ${lib.getExe vm.config.system.build.vm} "$@"
        '';
      });
    };
  };
}
