{ config, inputs, ... }:
{
  flake.modules = {
    # Sistema — integração e utilitários compartilhados do desktop.
    nixos.noctalia =
      { pkgs, ... }:
      {
        # Niri e Umbriel podem importar este módulo no mesmo host.
        key = "revachol.nixos.noctalia";
        home-manager.sharedModules = [ config.flake.modules.homeManager.noctalia ];

        # Integração com menus XDG do KDE, inclusive fora da sessão Plasma.
        # O prefixo seleciona plasma-applications.menu e vale para todas as sessões.
        environment.sessionVariables.XDG_MENU_PREFIX = "plasma-";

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
          # Niri e Umbriel iniciam o painel pela configuração de cada sessão.
          systemd.enable = false;
          package = inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default;
        };
      };
  };
}
