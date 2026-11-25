{ self, ... }:
{
  flake.modules.nixos.base = { lib, ... }: {
    nix = {
      gc = {
        # Coleta semanal dos caminhos sem raízes. Cada host pode escolher
        # sua política de gerações; a base usa uma janela de 30 dias.
        automatic = true;
        dates = "weekly";
        options = lib.mkDefault "--delete-older-than 30d";
      };
      optimise = {
        # Compartilha arquivos idênticos por hard links; não remove gerações.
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
