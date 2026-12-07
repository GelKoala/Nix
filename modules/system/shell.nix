{ ... }:
{
  flake.modules.nixos.personalbase =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      host = config.revachol.host;
      # Atalhos do shell e caminhos editáveis desta máquina.
      aliases = {
        ll = "ls -l";
        ".." = "cd ..";
        nix-rebuild = "revacholctl switch";
        update = "revacholctl update";
        revachol = "cd ${lib.escapeShellArg host.configDirectory}";
        "configuration.nix" =
          "nvim ${lib.escapeShellArg "${host.configDirectory}/modules/hosts/${host.flakeName}.nix"}";
        "home.nix" = "nvim ${lib.escapeShellArg "${host.configDirectory}/modules/hosts/user.nix"}";
        desligar-em-2h = "shutdown +120";
      };
      # Instala o revacholctl com o repositório e o host escolhidos no inventário.
      management = pkgs.writeShellApplication {
        name = "revacholctl";
        runtimeInputs = [
          pkgs.nix
          pkgs.git
        ];
        text = ''
          if [[ -z "''${REVACHOL_DIR:-}" ]]; then
            export REVACHOL_DIR=${lib.escapeShellArg host.configDirectory}
          fi
          if [[ -z "''${REVACHOL_HOST:-}" ]]; then
            export REVACHOL_HOST=${lib.escapeShellArg host.flakeName}
          fi
          ${builtins.readFile ./_scripts/revacholctl.sh}
        '';
      };
    in
    {
      environment.systemPackages = [ management ];

      environment.shells = with pkgs; [
        zsh
        fish
        bash
      ];

      programs = {
        fish = {
          enable = true;
          shellAliases = aliases;
        };
        zsh = {
          enable = true;
          shellAliases = aliases;
        };
        bash = {
          enable = true;
          shellAliases = aliases;
        };
      };
    };

  flake.modules.homeManager.personalbase =
    { config, ... }:
    {
      programs.zsh = {
        enable = true;
        dotDir = "${config.xdg.configHome}/zsh";
        # O NixOS inicializa o prompt e as sugestões de comandos.
        enableCompletion = false;
        history = {
          path = "${config.xdg.stateHome}/zsh/history";
          size = 2000;
          ignoreSpace = false;
        };
      };
    };
}
