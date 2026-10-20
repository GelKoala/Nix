{ ... }:
{
  perSystem =
    { pkgs, ... }:
    {
      formatter = pkgs.nixfmt-tree;

      devShells.python = pkgs.mkShell {
        packages = with pkgs; [
          python312
          pyright
        ];
      };
    };
}
