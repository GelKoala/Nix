{
  config,
  inputs,
  lib,
  self,
  ...
}:
let
  inventory = config.revachol.inventory;
  host = inventory.hosts.desktop;
  user = inventory.user;
  modules = config.flake.modules;
  md = modules.nixos;
  hm = modules.homeManager;
  cachyosKernels = inputs.nix-cachyos-kernel.legacyPackages.${host.system};
  storage = "/storage";
in
{
  revachol.inventory.hosts.desktop = {
    # Identidade da máquina e nome usado nos comandos de rebuild.
    flakeName = "desktop";
    system = "x86_64-linux";
    hostname = "gelkola";
    timezone = "America/Sao_Paulo";
    locale = "pt_BR.UTF-8";

    # Cópia editável usada pelo revacholctl e pela configuração do Umbriel.
    configDirectory = "${user.homeDirectory}/.revachol";
  };

  flake.nixosConfigurations.${host.flakeName} = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      ./_desktop/hardware.nix
      # Base gráfica e hardware desta máquina.
      md.desktop-base
      md.boot-uefi
      md.amdgpu
      md.desktop-peripherals

      # Sessão gráfica do desktop.
      md.umbriel

      # Atividades e serviços opcionais.
      md.development
      md.containers
      md.gaming
      md.backups
      ({ config, lib, ... }:
      let
        desktopHome = config.home-manager.users.${user.username};
      in
      {
        # O dispositivo vem do hardware desta instalação.
        fileSystems.${storage}.options = [
          "nofail"
          "x-systemd.device-timeout=10s"
        ];
        systemd.services."home-manager-${user.username}".after = [ "storage.mount" ];

        nixpkgs.hostPlatform = host.system;
        boot.kernelPackages = cachyosKernels.linuxPackages-cachyos-latest;
        specialisation.cachyos-lts.configuration = {
          boot.kernelPackages = lib.mkForce cachyosKernels.linuxPackages-cachyos-lts;
        };
        nix.settings = {
          substituters = [ "https://cache.lantian.pub/lantian" ];
          trusted-public-keys = [ "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=" ];
        };

        # Retenção do sistema: mantém dez gerações até a selecionada.
        # Após rollback, também preserva as gerações posteriores à selecionada.
        # O limite do menu de boot é independente; não apaga gerações da Store.
        # Desliga a exclusão por idade para não encurtar essa retenção.
        nix.gc.options = "";
        systemd.services.nix-gc.preStart = ''
          ${lib.getExe' config.nix.package "nix-env"} \
            --profile /nix/var/nix/profiles/system --delete-generations +10
        '';

        services.displayManager.defaultSession = "umbriel";
        users.users.${user.username}.shell = config.programs.fish.package;
        system.stateVersion = "25.11";

        revachol = {
          inherit host user;

          # Backup: destino, montagem necessária e dados adicionais protegidos.
          # Alterar o destino não move o repositório nem sua chave de recuperação.
          backup = {
            directory = "${storage}/Backup/NixOS/${host.flakeName}";
            mountPoint = storage;
            extraPaths = [
              "${storage}/Estudo"
              "${storage}/Projetos"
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

          # Atalhos de navegação para as bibliotecas existentes e o disco de dados.
          home.file = lib.mapAttrs (_: destination: {
            source = desktopHome.lib.file.mkOutOfStoreSymlink destination;
          }) {
            "Games/Storage" = "${storage}/Jogos";
            "Games/Steam/Local" = "${desktopHome.xdg.dataHome}/Steam/steamapps";
            "Games/Steam/Storage" = "${storage}/Jogos/Steam/steamapps";
            "Projects/Storage" = "${storage}/Projetos";
            "Media/Storage" = "${storage}/Media";
            "Estudo/Storage" = "${storage}/Estudo";
          };

          # Projeto de estudo: notas, registros de sessões em Registro/ e visuais em viz/.
          # Alterar o caminho prepara o novo destino; as notas existentes não são movidas.
          revachol.pi = {
            directory = "${storage}/Estudo/Revachol/2. Estudo/Aprendizado";
            mountPoint = storage;
          };

          # Relatórios de desempenho do MangoHud, capturados com Shift esquerdo + F2.
          # A criação da pasta segue esta opção; os relatórios antigos não são movidos.
          programs.mangohud.settings.output_folder = "${user.homeDirectory}/Relatorios/MangoHud";

          # Monitores, widgets e caminhos de wallpapers específicos desta máquina.
          xdg.configFile."umbriel/host.toml".source = ./_desktop/umbriel.toml;
          programs.noctalia.settings = builtins.fromTOML (builtins.readFile ./_desktop/noctalia.toml);
        };
      })
    ];
  };

  perSystem =
    { pkgs, system, ... }:
    lib.optionalAttrs (system == host.system) {
      apps.install-desktop = {
        type = "app";
        meta.description = "Instala o desktop Revachol em discos já montados em /mnt";
        program = lib.getExe (
          pkgs.writeShellApplication {
            name = "revachol-install-desktop";
            runtimeInputs = [
              pkgs.coreutils
              pkgs.git
              pkgs.util-linux
            ];
            text = ''
              revision=${lib.escapeShellArg (self.rev or "")}
              login=${lib.escapeShellArg user.username}
              config_directory=${lib.escapeShellArg host.configDirectory}
              ${builtins.readFile ./_desktop/install.sh}
            '';
          }
        );
      };
    };
}
