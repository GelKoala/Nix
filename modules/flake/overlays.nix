{ inputs, lib, ... }:
{
  flake.overlays.default = lib.composeManyExtensions [
    (final: prev: {
      sidemark = final.callPackage ../../packages/sidemark/package.nix { };
      libron = final.callPackage ../../packages/libron/package.nix { };
      zen-browser = inputs.zen-browser.packages.${prev.stdenv.hostPlatform.system}.default;
      dolphin = prev.kdePackages.dolphin;
    })
    (import ../../packages/overrides/dwarfs.nix)
    (import ../../packages/overrides/github-desktop.nix)
    (import ../../packages/overrides/gearlever.nix)
    (import ../../packages/overrides/liborbispkg.nix)
    (import ../../packages/overrides/qimgv.nix)
  ];

  perSystem =
    { system, ... }:
    {
      _module.args.pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
        overlays = [ inputs.self.overlays.default ];
      };
    };
}
