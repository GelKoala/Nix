{ config, inputs, ... }:
let
  modules = config.flake.modules;
in
{
  flake.modules = {
    nixos.base =
      {
        config,
        lib,
        ...
      }:
      let
        host = config.revachol.host;
      in
      {
        options.revachol.host = lib.mkOption { type = lib.types.attrs; };

        config = {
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
        };
      };

    nixos.personalbase =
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
        imports = [
          modules.nixos.base
          inputs.home-manager.nixosModules.home-manager
        ];

        options.revachol.user = lib.mkOption { type = lib.types.attrs; };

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

          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            backupFileExtension = "backup";
            sharedModules = [ modules.homeManager.personalbase ];
            users.${user.username}.revachol = {
              inherit user;
              configDirectory = host.configDirectory;
            };
          };
        };
      };

    nixos.serverbase = {
      imports = [ modules.nixos.base ];

      networking.firewall.enable = true;
      services.openssh = {
        enable = true;
        # Each host must explicitly allow its management interface and supply keys.
        openFirewall = false;
        settings = {
          PermitRootLogin = "no";
          PasswordAuthentication = false;
          KbdInteractiveAuthentication = false;
        };
      };
    };

    homeManager.personalbase =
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
