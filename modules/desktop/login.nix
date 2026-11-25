{ ... }:
{
  flake.modules.nixos.regreet = { config, ... }: {
    # Sistema — tela de login e seleção da sessão gráfica.
    # ReGreet habilita greetd; seu PAM inclui o login com GNOME Keyring.
    services.displayManager.regreet = {
      enable = true;
      cageArgs = [
        "-s"
        "-d"
        "-m"
        "last"
      ];
    };

    # Teclado da tela de login — Cage recebe o layout por variáveis XKB.
    systemd.services.greetd.environment = {
      XKB_DEFAULT_LAYOUT = config.services.xserver.xkb.layout;
      XKB_DEFAULT_VARIANT = config.services.xserver.xkb.variant;
      XKB_DEFAULT_OPTIONS = config.services.xserver.xkb.options;
    };
  };
}
