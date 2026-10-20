final: prev: {
  # Share the browser and its encrypted storage across Niri and Plasma.
  # Nixpkgs' Vivaldi launcher does not read vivaldi-flags.conf.
  vivaldi =
    (prev.vivaldi.override {
      commandLineArgs = prev.lib.concatStringsSep " " [
        "--ozone-platform-hint=auto"
        "--enable-features=UseOzonePlatform,WaylandWindowDecorations,VaapiVideoDecodeLinuxGL"
        "--password-store=gnome-libsecret"
      ];
    }).overrideAttrs
      (_: {
        version = "8.2.4133.89";
        src = final.fetchurl {
          url = "https://downloads.vivaldi.com/stable/vivaldi-stable_8.2.4133.89-1_amd64.deb";
          hash = "sha256-XajkvUyWpJJkBhHW+iNyf6DjFGo0bSR99XIHmn1fJ0g=";
        };
      });
}
