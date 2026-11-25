{ config, inputs, ... }:
{
  flake.modules = {
    # Sistema — integração e utilitários compartilhados do desktop.
    nixos.noctalia =
      { pkgs, ... }:
      {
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
          # O KDL do Niri inicia o painel. Evita um segundo lançamento por systemd.
          # No Umbriel, a inicialização depende do autostart escolhido no TOML.
          systemd.enable = false;
          package = inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default;
        };
      };
  };
}
