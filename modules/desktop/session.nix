{ ... }:
{
  flake.modules = {
    nixos.session =
      { pkgs, ... }:
      {
        environment.systemPackages = with pkgs; [
          geeqie
          wev
          discord
          kdePackages.akonadi
          kdePackages.kdepim-runtime
        ];

        # Niri already uses GNOME Keyring. Keep the same secrets in Plasma,
        # including Chromium's newer Secret portal encryption provider.
        services.gnome.gnome-keyring.enable = true;
        xdg.portal.config.kde = {
          default = [ "kde" ];
          "org.freedesktop.impl.portal.Settings" = [
            "kde"
            "gtk"
          ];
          "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
        };

        services = {
          xserver.enable = true;
          displayManager.sddm.enable = true;
          desktopManager.plasma6.enable = true;
        };

        programs = {
          # Keep the existing Plasma app set; unstable enables the full PIM suite.
          kde-pim.enable = false;
          dconf.enable = true;
          thunar.enable = true;
          xfconf.enable = true;
        };
      };

    homeManager.session =
      { lib, pkgs, ... }:
      {
        home.packages = with pkgs.kdePackages; [ kdf ];

        # libsecret uses whoever owns org.freedesktop.secrets, regardless of
        # --password-store. Leave that bus name to GNOME Keyring in both sessions.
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
