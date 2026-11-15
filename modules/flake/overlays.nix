{ inputs, lib, ... }:
{
  flake.overlays.default = lib.composeManyExtensions [
    (final: prev: {
      fluxer = inputs.fluxer.packages.${prev.stdenv.hostPlatform.system}.default;
      hermes-agent = inputs.hermes-agent.packages.${prev.stdenv.hostPlatform.system}.default;
      sidemark = final.callPackage ../../packages/sidemark/package.nix { };
      libron = final.callPackage ../../packages/libron/package.nix { };
      zen-browser = inputs.zen-browser.packages.${prev.stdenv.hostPlatform.system}.default;
      dolphin = prev.kdePackages.dolphin;
    })
    (import ../../packages/overrides/vivaldi.nix)
    (import ../../packages/overrides/github-desktop.nix)
    (import ../../packages/overrides/appimage.nix)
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
