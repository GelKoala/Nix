{ ... }:
{
  flake.modules = {
    nixos.core =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        host = config.revachol.host;
        user = config.revachol.user;
      in
      {
        options.revachol = {
          host = lib.mkOption { type = lib.types.attrs; };
          user = lib.mkOption { type = lib.types.attrs; };
        };

        config = {
          environment.systemPackages = with pkgs; [
            vim
            neovim
            wget
            git
            cachix
            zip
            unzip
            ncdu
            btop
            nvtopPackages.amd
          ];

          users = {
            defaultUserShell = pkgs.zsh;
            users.${user.username} = {
              isNormalUser = true;
              description = user.name;
              extraGroups = [
                "networkmanager"
                "wheel"
              ];
              packages = with pkgs; [ kdePackages.kate ];
            };
          };

          networking = {
            hostName = host.hostname;
            networkmanager.enable = true;
          };

          time.timeZone = host.timezone;
          i18n = {
            defaultLocale = "en_US.UTF-8";
            extraLocaleSettings = {
              LC_ADDRESS = host.locale;
              LC_IDENTIFICATION = host.locale;
              LC_MEASUREMENT = host.locale;
              LC_MONETARY = host.locale;
              LC_NAME = host.locale;
              LC_NUMERIC = host.locale;
              LC_PAPER = host.locale;
              LC_TELEPHONE = host.locale;
              LC_TIME = host.locale;
            };
          };
          services.xserver.xkb = {
            layout = "br";
            variant = "";
          };
          console.keyMap = "br-abnt2";

          system.stateVersion = "25.11";
        };
      };

    homeManager.core =
      { config, lib, ... }:
      let
        user = config.revachol.user;
      in
      {
        options.revachol.user = lib.mkOption { type = lib.types.attrs; };

        config = {
          programs.home-manager.enable = true;
          home = {
            username = user.username;
            homeDirectory = "/home/${user.username}";
            stateVersion = "25.11";
          };
        };
      };
  };
}
