{ config, ... }:
let
  homeModule = config.flake.modules.homeManager.umbriel;
in
{
  flake.modules = {
    nixos.umbriel =
      { ... }:
      {
        programs.umbriel.enable = true;
        home-manager.sharedModules = [ homeModule ];

        # Keep an active session running across rebuilds, like Niri.
        systemd.user.services.umbriel = {
          restartIfChanged = false;
          stopIfChanged = false;
        };
      };

    homeManager.umbriel =
      { config, ... }:
      {
        xdg.configFile."umbriel/config.toml".source =
          config.lib.file.mkOutOfStoreSymlink "${config.revachol.configDirectory}/modules/desktop/_umbriel/config.toml";
      };
  };
}
