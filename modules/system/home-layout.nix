{ ... }:
{
  flake.modules.homeManager.desktop.xdg.userDirs = {
    enable = true;
    createDirectories = true;
    setSessionVariables = true;
  };

  flake.modules.homeManager.base =
    { config, lib, ... }:
    {
      xdg = {
        enable = true;
      };

      home.sessionVariables = {
        NPM_CONFIG_CACHE = "${config.xdg.cacheHome}/npm";
        PYTHON_HISTORY = "${config.xdg.stateHome}/python/history";
      };

      # Retain the old configuration and copy histories once on migration.
      home.activation.xdgApplicationState = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run mkdir -p ${lib.escapeShellArg "${config.xdg.cacheHome}/npm"} \
          ${lib.escapeShellArg "${config.xdg.stateHome}/python"} \
          ${lib.escapeShellArg "${config.xdg.stateHome}/zsh"}

        homeDirectory=${lib.escapeShellArg config.home.homeDirectory}
        stateDirectory=${lib.escapeShellArg config.xdg.stateHome}
        for application in python zsh; do
          oldHistory="$homeDirectory/.''${application}_history"
          newHistory="$stateDirectory/$application/history"
          if [[ -f "$oldHistory" && ! -e "$newHistory" ]]; then
            run cp -p -- "$oldHistory" "$newHistory"
          fi
        done

        backupDirectory="$stateDirectory/revachol/legacy"
        for name in .gitconfig .zshrc; do
          legacy="$homeDirectory/$name"
          if [[ -f "$legacy" && ! -L "$legacy" ]]; then
            run mkdir -p -m 0700 "$backupDirectory"
            run mv --backup=numbered -- "$legacy" "$backupDirectory/$name"
          fi
        done
      '';
    };
}
