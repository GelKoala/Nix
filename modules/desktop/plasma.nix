{ config, ... }:
let
  homeModule = config.flake.modules.homeManager.plasma;
in
{
  flake.modules = {
    nixos.plasma =
      { config, pkgs, ... }:
      {
        home-manager.sharedModules = [ homeModule ];
        users.users.${config.revachol.user.username}.packages = [ pkgs.kdePackages.kate ];
        environment.systemPackages = with pkgs.kdePackages; [
          akonadi
          kdepim-runtime
        ];

        services = {
          xserver.enable = true;
          desktopManager.plasma6.enable = true;
        };
        programs.kde-pim.enable = false;

        # Plasma otherwise starts Baloo alongside KWin, before the display
        # variables are imported. Only order it; Niri must not start Plasma.
        systemd.user.services.kde-baloo = {
          overrideStrategy = "asDropin";
          after = [ "plasma-core.target" ];
        };

        # Share GNOME Keyring with Niri, including Chromium's Secret portal.
        xdg.portal.config.kde = {
          default = [ "kde" ];
          "org.freedesktop.impl.portal.Settings" = [
            "kde"
            "gtk"
          ];
          "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
        };
      };

    homeManager.plasma =
      { lib, pkgs, ... }:
      {
        home.packages = [ pkgs.kdePackages.kdf ];

        # Leave org.freedesktop.secrets to GNOME Keyring in both sessions.
        home.activation.gnomeKeyringSecretService = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          run ${pkgs.kdePackages.kconfig}/bin/kwriteconfig6 \
            --file kwalletrc --group org.freedesktop.secrets \
            --key apiEnabled --type bool false
        '';

        systemd.user.services."drkonqi-coredump-pickup" = {
          Unit.ConditionPathExists = "!/home";
          Service.ExecStart = "/run/current-system/sw/bin/true";
        };
      };
  };
}
