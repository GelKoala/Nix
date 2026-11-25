{ config, inputs, ... }:
{
  flake.modules.nixos.development = {
    # A integração do aplicativo Codex é fornecida pelo input dedicado.
    imports = [
      inputs.codex-desktop-linux.nixosModules.default
    ];
    home-manager.sharedModules = [ config.flake.modules.homeManager.development ];
    programs.codexDesktopLinux.enable = true;
  };

  flake.modules.homeManager.development =
    { pkgs, ... }:
    let
      py313 = pkgs.python313;
    in
    {
      home.packages = with pkgs; [
        # Runtimes e gerenciadores usados pelos projetos locais.
        pnpm
        yarn
        nodejs_24
        (py313.withPackages (ps: [
          ps.pypdf
        ]))
        # Clientes de banco de dados, assistentes de código e interface do GitHub.
        dbeaver-bin
        opencode
        codex
        github-desktop
      ];

      # Encaminha links do GitHub e retornos de autenticação ao cliente desktop.
      xdg.mimeApps.defaultApplications = {
        "x-scheme-handler/x-github-client" = "github-desktop.desktop";
        "x-scheme-handler/x-github-desktop-auth" = "github-desktop.desktop";
        "x-scheme-handler/x-github-desktop-dev-auth" = "github-desktop.desktop";
      };

      # Ativa ambientes por diretório com o suporte a Nix do nix-direnv.
      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;
      };
    };
}
