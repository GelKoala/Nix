{
  config,
  inputs,
  lib,
  ...
}:
let
  modules = config.flake.modules;
  user = config.revachol.inventory.user;
in
{
  # Avaliação das composições e testes de arquivos/scripts; não inicia VMs.
  perSystem =
    { pkgs, system, ... }:
    let
      testHome = "/tmp/revachol-check/home with spaces";
      piWorkspace = "${testHome}/Projeto de estudo";
      # isContainer dispensa discos e bootloader apenas nestas composições de teste.
      makeSystem =
        selectedModules:
        inputs.nixpkgs.lib.nixosSystem {
          modules = selectedModules ++ [
            {
              nixpkgs.hostPlatform = system;
              boot.isContainer = true;
              system.stateVersion = "25.11";
              revachol = {
                host = {
                  hostname = "revachol-check";
                  timezone = "Etc/UTC";
                  locale = "en_US.UTF-8";
                };
              };
            }
          ];
        };
      personalSettings = {
        revachol.host = {
          flakeName = "check";
          configDirectory = "/tmp/revachol-check/config";
        };
        revachol.user = user // {
          homeDirectory = testHome;
        };
        home-manager.users.${user.username}.home.stateVersion = "25.11";
      };
      minimal = (makeSystem [ modules.nixos.base ]).config;
      server = (makeSystem [ modules.nixos.serverbase ]).config;
      personal =
        (makeSystem [
          modules.nixos.personalbase
          personalSettings
        ]).config;
      niriDesktop =
        (makeSystem [
          modules.nixos.desktop-base
          modules.nixos.niri
          personalSettings
        ]).config;
      umbrielDesktop =
        (makeSystem [
          modules.nixos.desktop-base
          modules.nixos.umbriel
          personalSettings
        ]).config;
      home = configuration: configuration.home-manager.users.${user.username};
      # Avalia apenas o Home Manager para testar a preparação do projeto do Pi.
      piHome =
        (inputs.home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          modules = [
            modules.homeManager.pi
            {
              home = {
                inherit (user) username;
                homeDirectory = testHome;
                stateVersion = "25.11";
              };
              revachol.pi.directory = piWorkspace;
            }
          ];
        }).config;
      isMinimal =
        configuration:
        !(configuration ? home-manager)
        && !(configuration.revachol ? user)
        && !(builtins.hasAttr user.username configuration.users.users)
        && configuration.nixpkgs.overlays == [ ]
        && !(configuration.nixpkgs.config.allowUnfree or false)
        && !configuration.programs.zsh.enable
        && !configuration.programs.niri.enable
        && !configuration.programs.umbriel.enable
        && !configuration.services.greetd.enable
        && !configuration.services.xserver.enable
        && !configuration.hardware.graphics.enable
        && !configuration.programs.steam.enable
        && !configuration.virtualisation.podman.enable
        &&
          lib.intersectLists [
            "git"
            "neovim"
            "cachix"
            "btop"
            "zsh"
            "fish"
            "revacholctl"
          ] (map lib.getName configuration.environment.systemPackages) == [ ];
      niriCheck =
        name: configuration:
        pkgs.runCommand name
          {
            nativeBuildInputs = [ configuration.programs.niri.package ];
          }
          ''
            cp ${../desktop/_niri/config.kdl} config.kdl
            cp ${(home configuration).xdg.configFile."niri/host.kdl".source} host.kdl
            cp ${(home configuration).xdg.configFile."niri/stylix.kdl".source} stylix.kdl
            substituteInPlace config.kdl \
              --replace-fail '~/.config/niri/host.kdl' './host.kdl' \
              --replace-fail '~/.config/niri/stylix.kdl' './stylix.kdl'
            niri validate --config config.kdl
            touch "$out"
          '';
      umbrielCheck =
        name: configuration:
        let
          files = (home configuration).xdg.configFile;
        in
        pkgs.runCommand name { nativeBuildInputs = [ configuration.programs.umbriel.package ]; } ''
          ln -s ${../desktop/_umbriel/config.toml} config.toml
          ln -s ${files."umbriel/stylix.toml".source} stylix.toml
          ${lib.optionalString (files ? "umbriel/host.toml") ''
            ln -s ${files."umbriel/host.toml".source} host.toml
          ''}
          umbriel config validate -c config.toml
          touch "$out"
        '';
    in
    {
      checks.revacholctl =
        pkgs.runCommand "revacholctl-tests"
          {
            nativeBuildInputs = [
              pkgs.bash
              pkgs.python3
            ];
          }
          ''
            python ${../../tests/revacholctl.py} ${../system/_scripts/revacholctl.sh}
            touch "$out"
          '';

      checks.base-headless =
        assert lib.assertMsg (
          isMinimal minimal && !minimal.services.openssh.enable
        ) "A base mínima passou a depender do ambiente pessoal, de serviços ou do desktop.";
        builtins.seq minimal.system.build.toplevel.drvPath (
          pkgs.runCommand "base-headless" { } ''touch "$out"''
        );

      checks.server-minimal =
        assert lib.assertMsg (
          isMinimal server
          && server.networking.firewall.enable
          && server.services.openssh.enable
          && !server.services.openssh.openFirewall
          && !server.services.openssh.settings.PasswordAuthentication
          && !server.services.openssh.settings.KbdInteractiveAuthentication
          && server.services.openssh.settings.PermitRootLogin == "no"
          && server.networking.firewall.allowedTCPPorts == [ ]
          && server.networking.firewall.allowedUDPPorts == [ ]
        ) "A base do servidor passou a depender do ambiente pessoal ou a expor acesso administrativo.";
        builtins.seq server.system.build.toplevel.drvPath (
          pkgs.runCommand "server-minimal" { } ''touch "$out"''
        );

      checks.personal-headless =
        assert lib.assertMsg (
          !personal.programs.niri.enable
          && !personal.programs.umbriel.enable
          && !personal.services.greetd.enable
          && !personal.services.xserver.enable
          && !personal.hardware.graphics.enable
          && !(home personal).xdg.userDirs.enable
        ) "A base pessoal passou a depender do ambiente gráfico.";
        builtins.seq personal.system.build.toplevel.drvPath (
          pkgs.runCommand "personal-headless" { } ''touch "$out"''
        );

      checks.desktop-niri-minimal =
        assert lib.assertMsg (
          niriDesktop.programs.niri.enable
          && niriDesktop.services.greetd.enable
          && !niriDesktop.systemd.user.services.niri.restartIfChanged
          && !niriDesktop.systemd.user.services.niri.stopIfChanged
          && !(niriDesktop.services.desktopManager.plasma6.enable)
          && !(niriDesktop.programs.steam.enable)
          && !(niriDesktop.virtualisation.podman.enable)
          && !(home niriDesktop).programs.tmux.enable
          && !(home niriDesktop).programs.direnv.enable
          && (home niriDesktop).xdg.userDirs.enable
          && !(lib.hasInfix "/storage/" (builtins.toJSON (home niriDesktop).programs.noctalia.settings))
          && (home niriDesktop).xdg.configFile."niri/host.kdl".text == ""
        ) "A base gráfica com Niri passou a depender de outro recurso ou desta máquina.";
        builtins.seq niriDesktop.system.build.toplevel.drvPath (
          niriCheck "desktop-niri-minimal" niriDesktop
        );

      checks.niri-desktop = niriCheck "niri-desktop" config.flake.nixosConfigurations.desktop.config;

      checks.desktop-umbriel-minimal =
        assert lib.assertMsg (
          umbrielDesktop.programs.umbriel.enable
          && !umbrielDesktop.programs.niri.enable
          && (home umbrielDesktop).programs.noctalia.enable
          && !(home umbrielDesktop).programs.noctalia.systemd.enable
          && !((home umbrielDesktop).xdg.configFile ? "umbriel/host.toml")
          && !umbrielDesktop.systemd.user.services.umbriel.restartIfChanged
          && !umbrielDesktop.systemd.user.services.umbriel.stopIfChanged
        ) "A sessão Umbriel deixou de ser independente ou passou a encerrar durante rebuilds.";
        builtins.seq umbrielDesktop.system.build.toplevel.drvPath (
          umbrielCheck "desktop-umbriel-minimal" umbrielDesktop
        );

      checks.umbriel-desktop = builtins.seq config.flake.nixosConfigurations.desktop.config.system.build.toplevel.drvPath (
        umbrielCheck "umbriel-desktop" config.flake.nixosConfigurations.desktop.config
      );

      checks.pi-project = pkgs.runCommand "pi-project" { nativeBuildInputs = [ pkgs.bash ]; } ''
        bash ${../../tests/pi-project.sh} ${lib.escapeShellArg piWorkspace} \
          ${pkgs.writeText "pi-project-activation.sh" piHome.home.activation.piLearningProject.data}
        touch "$out"
      '';

      checks.home-layout =
        pkgs.runCommand "home-layout"
          {
            nativeBuildInputs = [
              pkgs.bash
              pkgs.git
              pkgs.git-lfs
              pkgs.zsh
            ];
          }
          ''
            bash ${../../tests/home-layout.sh} ${lib.escapeShellArg testHome} \
              ${pkgs.writeText "home-layout-activation.sh" (home personal)
              .home.activation.xdgApplicationState.data}
            test "$(git config --file ${
              (home personal).xdg.configFile."git/config".source
            } --get user.name)" = ${lib.escapeShellArg user.git.name}
            test "$(git config --file ${
              (home personal).xdg.configFile."git/config".source
            } --get user.email)" = ${lib.escapeShellArg user.git.email}
            GIT_CONFIG_GLOBAL=${(home personal).xdg.configFile."git/config".source} git lfs install --skip-repo
            zsh -n ${(home personal).home.file.".config/zsh/.zshrc".source}
            touch "$out"
          '';
    };
}
