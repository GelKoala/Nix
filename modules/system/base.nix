{ config, inputs, ... }:
let
  homeBase = config.flake.modules.homeManager.base;
in
{
  flake.modules = {
    nixos.base =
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
        imports = [ inputs.home-manager.nixosModules.home-manager ];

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
          ];

          users = {
            defaultUserShell = pkgs.zsh;
            users.${user.username} = {
              isNormalUser = true;
              home = user.homeDirectory;
              description = user.name;
              extraGroups = [ "wheel" ];
            };
          };

          networking = {
            hostName = host.hostname;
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
          console.keyMap = "br-abnt2";

          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            backupFileExtension = "backup";
            sharedModules = [ homeBase ];
            users.${user.username}.revachol = {
              inherit user;
              configDirectory = host.configDirectory;
            };
          };
        };
      };

    homeManager.base =
      { config, lib, ... }:
      let
        user = config.revachol.user;
      in
      {
        options.revachol = {
          user = lib.mkOption { type = lib.types.attrs; };
          configDirectory = lib.mkOption {
            type = lib.types.str;
            description = "Cópia editável da configuração, fora da Nix store.";
          };
        };

        config = {
          programs.home-manager.enable = true;
          home = {
            username = user.username;
            homeDirectory = user.homeDirectory;
          };
        };
      };
  };
}
