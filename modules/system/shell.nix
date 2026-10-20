{ ... }:
{
  flake.modules.nixos.shell =
    { config, pkgs, ... }:
    let
      host = config.revachol.host;
      user = config.revachol.user;
      aliases = {
        ll = "ls -l";
        ".." = "cd ..";
        nix-rebuild = "sudo nixos-rebuild switch --flake .#${host.flakeName}";
        update = "nix flake update --flake /home/${user.username}/.revachol";
        revachol = "cd /home/${user.username}/.revachol";
        "configuration.nix" = "sudo nvim modules/hosts/${host.flakeName}.nix";
        "home.nix" = "sudo nvim modules/hosts/${host.flakeName}.nix";
        sleep = "shutdown 120";
      };
    in
    {
      environment.shells = with pkgs; [
        zsh
        fish
        bash
      ];

      programs = {
        zsh = {
          enable = true;
          shellAliases = aliases;
        };
        bash = {
          enable = true;
          shellAliases = aliases;
        };
      };
    };
}
