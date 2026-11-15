{ self, ... }:
{
  flake.modules.nixos.base = {
    nix = {
      gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 30d";
      };
      optimise = {
        automatic = true;
        dates = [ "weekly" ];
      };
      settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
      };
    };
  };

  flake.modules.nixos.personalbase.nixpkgs = {
    overlays = [ self.overlays.default ];
    config.allowUnfree = true;
  };
}
