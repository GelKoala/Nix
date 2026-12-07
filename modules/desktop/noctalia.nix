{ config, inputs, ... }:
{
  flake.modules = {
    # Sistema — integração e utilitários compartilhados do desktop.
    nixos.noctalia =
      { pkgs, ... }:
      {
        key = "revachol.nixos.noctalia";
        home-manager.sharedModules = [ config.flake.modules.homeManager.noctalia ];

        environment.systemPackages = with pkgs; [
          procps
          playerctl
          wl-clipboard
          cliphist
          brightnessctl
          ddcutil
          pwvucontrol
          pavucontrol
          networkmanagerapplet
          upower
          swaybg
        ];
      };

    # Usuário — painel e sua forma de inicialização.
    # Tema e preferências ficam em appearance/noctalia.nix.
    homeManager.noctalia =
      { pkgs, ... }:
      {
        imports = [ inputs.noctalia.homeModules.default ];

        programs.noctalia = {
          enable = true;
          # Umbriel inicia o painel pela configuração da sessão.
          systemd.enable = false;
          package = inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default;
        };
      };
  };
}
