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
  perSystem =
    { pkgs, system, ... }:
    let
      testHome = "/tmp/revachol-check/home with spaces";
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
                  flakeName = "check";
                  hostname = "revachol-check";
                  timezone = "Etc/UTC";
                  locale = "en_US.UTF-8";
                  configDirectory = "/tmp/revachol-check/config";
                };
                user = user // {
                  homeDirectory = testHome;
                };
              };
              home-manager.users.${user.username}.home.stateVersion = "25.11";
            }
          ];
        };
      headless = (makeSystem [ modules.nixos.base ]).config;
      workstation =
        (makeSystem [
          modules.nixos.workstation
          modules.nixos.niri
        ]).config;
      umbrielWorkstation =
        (makeSystem [
          modules.nixos.workstation
          modules.nixos.umbriel
        ]).config;
      home = configuration: configuration.home-manager.users.${user.username};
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
        pkgs.runCommand name { nativeBuildInputs = [ configuration.programs.umbriel.package ]; } ''
          umbriel config validate -c ${../desktop/_umbriel/config.toml}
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
          !headless.programs.niri.enable
          && !headless.programs.umbriel.enable
          && !headless.services.greetd.enable
          && !headless.services.xserver.enable
          && !headless.hardware.graphics.enable
          && !(home headless).xdg.userDirs.enable
        ) "A base passou a depender do ambiente gráfico.";
        builtins.seq headless.system.build.toplevel.drvPath (
          pkgs.runCommand "base-headless" { } ''touch "$out"''
        );

      checks.workstation-minimal =
        assert lib.assertMsg (
          workstation.programs.niri.enable
          && workstation.services.greetd.enable
          && !(workstation.services.desktopManager.plasma6.enable)
          && !(workstation.programs.steam.enable)
          && !(workstation.virtualisation.podman.enable)
          && !(home workstation).programs.tmux.enable
          && !(home workstation).programs.direnv.enable
          && (home workstation).xdg.userDirs.enable
          && !(lib.hasInfix "/storage/" (builtins.toJSON (home workstation).programs.noctalia.settings))
          && (home workstation).xdg.configFile."niri/host.kdl".text == ""
        ) "A workstation mínima passou a depender de outro recurso ou desta máquina.";
        builtins.seq workstation.system.build.toplevel.drvPath (
          niriCheck "workstation-minimal" workstation
        );

      checks.niri-desktop = niriCheck "niri-desktop" config.flake.nixosConfigurations.desktop.config;

      checks.umbriel-workstation =
        assert lib.assertMsg (
          umbrielWorkstation.programs.umbriel.enable
          && !umbrielWorkstation.programs.niri.enable
          && !((home umbrielWorkstation).programs.noctalia.enable or false)
          && !((home umbrielWorkstation).xdg.configFile ? "umbriel/host.toml")
          && !((home umbrielWorkstation).xdg.configFile ? "umbriel/stylix.toml")
          && !umbrielWorkstation.systemd.user.services.umbriel.restartIfChanged
          && !umbrielWorkstation.systemd.user.services.umbriel.stopIfChanged
        ) "A sessão Umbriel deixou de ser independente ou passou a encerrar durante rebuilds.";
        builtins.seq umbrielWorkstation.system.build.toplevel.drvPath (
          umbrielCheck "umbriel-workstation" umbrielWorkstation
        );

      checks.umbriel-desktop = builtins.seq config.flake.nixosConfigurations.desktop.config.system.build.toplevel.drvPath (
        umbrielCheck "umbriel-desktop" config.flake.nixosConfigurations.desktop.config
      );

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
              ${pkgs.writeText "home-layout-activation.sh" (home headless)
              .home.activation.xdgApplicationState.data}
            test "$(git config --file ${
              (home headless).xdg.configFile."git/config".source
            } --get user.name)" = ${lib.escapeShellArg user.git.name}
            test "$(git config --file ${
              (home headless).xdg.configFile."git/config".source
            } --get user.email)" = ${lib.escapeShellArg user.git.email}
            GIT_CONFIG_GLOBAL=${(home headless).xdg.configFile."git/config".source} git lfs install --skip-repo
            zsh -n ${(home headless).home.file.".config/zsh/.zshrc".source}
            touch "$out"
          '';
    };
}
