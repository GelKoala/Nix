{ ... }:
{
  flake.modules.nixos.regreet = { config, ... }: {
    services.displayManager.regreet = {
      enable = true;
      cageArgs = [
        "-s"
        "-d"
        "-m"
        "last"
      ];
    };

    # ReGreet habilita greetd, cujo PAM de login desbloqueia o GNOME Keyring.

    # Cage uses XKB environment variables for the greeter keyboard.
    systemd.services.greetd.environment = {
      XKB_DEFAULT_LAYOUT = config.services.xserver.xkb.layout;
      XKB_DEFAULT_VARIANT = config.services.xserver.xkb.variant;
      XKB_DEFAULT_OPTIONS = config.services.xserver.xkb.options;
    };
  };
}
