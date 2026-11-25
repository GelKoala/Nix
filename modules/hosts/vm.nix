{
  config,
  inputs,
  lib,
  ...
}:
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
      # Hardware QEMU e acesso direto pelo console ficam restritos ao laboratório.
      "${inputs.nixpkgs}/nixos/modules/virtualisation/qemu-vm.nix"
      {
        nixpkgs.hostPlatform = host.system;
        system.stateVersion = "25.11";
        revachol.host = host;

        virtualisation = {
          graphics = false;
          memorySize = 2048;
          cores = 2;
          # Tamanho inicial em MiB; não redimensiona um disco já existente.
          diskSize = 16384;
          # Mantém a Store gravável no disco persistente do convidado.
          writableStoreUseTmpfs = false;
          # Rede padrão do QEMU, sem publicar portas do convidado no host.
          forwardPorts = [ ];
        };

        # Acesso local de laboratório; não usar esta política em um servidor real.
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

  perSystem =
    { pkgs, system, ... }:
    lib.optionalAttrs (system == host.system) {
      apps.vm = {
        type = "app";
        meta.description = "Inicia o laboratório do servidor com disco persistente";
        program = lib.getExe (
          pkgs.writeShellApplication {
            name = "revachol-vm";
            runtimeInputs = [ pkgs.coreutils ];
            text = ''
              umask 077
              # Preserva a escolha explícita de disco; o padrão independe do diretório atual.
              if [[ -z "''${NIX_DISK_IMAGE:-}" ]]; then
                vm_state_dir="''${XDG_STATE_HOME:-$HOME/.local/state}/revachol/vm"
                mkdir -p -- "$vm_state_dir"
                export NIX_DISK_IMAGE="$vm_state_dir/server.qcow2"
              fi
              exec ${lib.getExe vm.config.system.build.vm} "$@"
            '';
          }
        );
      };
    };
}
