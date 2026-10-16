{ ... }:
{
  flake.modules = {
    nixos.environment =
      { pkgs, ... }:
      {
        environment.systemPackages = with pkgs; [
          geeqie
          wev
          discord
        ];

        security.rtkit.enable = true;
        # Niri already uses GNOME Keyring. Keep the same secrets in Plasma,
        # including Chromium's newer Secret portal encryption provider.
        services.gnome.gnome-keyring.enable = true;
        xdg.portal.config.kde = {
          default = [ "kde" ];
          "org.freedesktop.impl.portal.Settings" = [ "kde" "gtk" ];
          "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
        };

        services = {
          pulseaudio.enable = false;
          pipewire = {
            enable = true;
            alsa.enable = true;
            alsa.support32Bit = true;
            pulse.enable = true;
            extraConfig.pipewire-pulse."99-block-source-volume" = {
              "pulse.rules" = [
                {
                  matches = [ { } ];
                  actions.quirks = [ "block-source-volume" ];
                }
              ];
            };
          };
          printing.enable = true;
          xserver.enable = true;
          displayManager.sddm.enable = true;
          desktopManager.plasma6.enable = true;
          libinput = {
            enable = true;
            mouse = {
              accelProfile = "flat";
              accelSpeed = "0";
            };
            touchpad = {
              accelProfile = "flat";
              accelSpeed = "0";
            };
          };
        };

        programs = {
          dconf.enable = true;
          thunar.enable = true;
          xfconf.enable = true;
        };

        fonts.packages = with pkgs; [
          jetbrains-mono
          nerd-fonts.jetbrains-mono
        ];
      };

    homeManager.environment =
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
