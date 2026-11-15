{ config, ... }:
let
  homeModule = config.flake.modules.homeManager.plasma;
in
{
  flake.modules = {
    nixos.plasma =
      { pkgs, ... }:
      {
        home-manager.sharedModules = [ homeModule ];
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
      { pkgs, ... }:
      {
        home.packages = with pkgs.kdePackages; [
          kate
          kdf
        ];

        # Leave org.freedesktop.secrets to GNOME Keyring in both sessions.
        qt.kde.settings.kwalletrc."org.freedesktop.secrets".apiEnabled = false;

        systemd.user.services."drkonqi-coredump-pickup" = {
          Unit.ConditionPathExists = "!/home";
          Service.ExecStart = "/run/current-system/sw/bin/true";
        };
      };
  };
}
