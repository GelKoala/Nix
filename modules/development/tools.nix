{ ... }:
{
  flake.modules.homeManager.tools =
    { pkgs, ... }:
    let
      py313 = pkgs.python313;
    in
    {
      home.packages = with pkgs; [
        pnpm
        yarn
        nodejs_24
        unstable.codex
        (py313.withPackages (ps: [
          ps.pypdf
        ]))
      ];

      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;
      };
    };
}
