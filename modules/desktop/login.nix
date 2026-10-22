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

    # greetd includes the login PAM stack, which unlocks GNOME Keyring.
    # ReGreet remembers the last selected session for each user.
    services.greetd.enable = true;

    # Cage uses XKB environment variables for the greeter keyboard.
    systemd.services.greetd.environment = {
      XKB_DEFAULT_LAYOUT = config.services.xserver.xkb.layout;
      XKB_DEFAULT_VARIANT = config.services.xserver.xkb.variant;
      XKB_DEFAULT_OPTIONS = config.services.xserver.xkb.options;
    };
  };
}
