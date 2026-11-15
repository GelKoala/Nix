{ config, inputs, ... }:
{
  flake.modules.nixos.development = {
    imports = [
      config.flake.modules.nixos.containers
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
        pnpm
        yarn
        nodejs_24
        (py313.withPackages (ps: [
          ps.pypdf
        ]))
        podman-desktop
        dbeaver-bin
        hermes-agent
        opencode
        codex
        github-desktop
      ];

      xdg.mimeApps.defaultApplications = {
        "x-scheme-handler/x-github-client" = "github-desktop.desktop";
        "x-scheme-handler/x-github-desktop-auth" = "github-desktop.desktop";
        "x-scheme-handler/x-github-desktop-dev-auth" = "github-desktop.desktop";
      };

      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;
      };
    };
}
