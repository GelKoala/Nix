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
          # Identidade e formatos regionais vêm do inventário do host.
          networking = {
            hostName = host.hostname;
          };

          time.timeZone = host.timezone;
          i18n = {
            # Interface em inglês; datas, medidas e moeda seguem o locale do host.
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
          # Ferramentas básicas disponíveis mesmo fora da sessão gráfica.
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
            # Sistema e usuário compartilham o mesmo conjunto de pacotes.
            useGlobalPkgs = true;
            useUserPackages = true;
            backupFileExtension = "backup";
            sharedModules = [ modules.homeManager.personalbase ];
            users.${user.username}.revachol = {
              inherit user;
              # Caminho da cópia editável; módulos do usuário o usam fora da store.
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
        # Cada host deve liberar sua interface de administração e fornecer chaves.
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
