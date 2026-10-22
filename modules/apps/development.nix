{ config, ... }:
{
  flake.modules.nixos.development = {
    imports = [ config.flake.modules.nixos.containers ];
    home-manager.sharedModules = [ config.flake.modules.homeManager.development ];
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
      ];

      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;
      };
    };
}
