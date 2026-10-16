{ ... }:
{
  flake.modules.nixos.appearance =
    { pkgs, ... }:
    {
      # Additional fonts available to applications, independent of Stylix defaults.
      # Download URLs and hashes belong to the package definitions in packages/.
      fonts.packages = [ pkgs.libron ];
    };
}
