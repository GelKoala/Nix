{ config, ... }:
let
  homeModule = config.flake.modules.homeManager.applications;
in
{
  flake.modules.nixos.applications =
    { pkgs, ... }:
    {
      home-manager.sharedModules = [ homeModule ];

      environment.systemPackages = with pkgs; [
        geeqie
        wev
        discord
      ];

      programs = {
        appimage = {
          enable = true;
          binfmt = true;
        };
        thunar.enable = true;
      };
    };

  flake.modules.homeManager.applications =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      apps = config.revachol.user.apps;
      archiveManager = "org.kde.ark.desktop";
    in
    {
      home.packages = with pkgs; [
        _7zz
        unar
        foot
        hello
        qimgv
        fluxer
        (symlinkJoin {
          name = "vesktop";
          paths = [ vesktop ];
          nativeBuildInputs = [ makeWrapper ];
          postBuild = ''wrapProgram $out/bin/vesktop --add-flags "--disable-features=WebRtcAllowInputVolumeAdjustment"'';
        })
        gearlever
        jamesdsp
        keepassxc
        innoextract
        croc
        kdePackages.ark
        protonmail-bridge
        zen-browser
        vivaldi
        ntfs3g
      ];

      programs.kitty = {
        enable = true;
        settings.confirm_os_window_close = 0;
      };

      xdg = {
        # Keep the autostart entry on the same package as home.packages.
        # JamesDSP's own entry otherwise retains an old /nix/store path.
        configFile."autostart/jdsp-gui.desktop".text = ''
          [Desktop Entry]
          Type=Application
          Name=JamesDSP for Linux
          Exec=${lib.getExe pkgs.jamesdsp} --tray
          Icon=jamesdsp
          StartupNotify=false
          Terminal=false
          X-GNOME-Autostart-enabled=true
          X-KDE-autostart-after=panel
          X-KDE-autostart-phase=2
        '';
        configFile."mimeapps.list".force = true;
        mimeApps = {
          enable = true;
          defaultApplications = {
            "application/xhtml+xml" = apps.browser.desktop;
            "text/html" = apps.browser.desktop;
            "x-scheme-handler/http" = apps.browser.desktop;
            "x-scheme-handler/https" = apps.browser.desktop;
            "image/png" = apps.imageViewer.desktop;
            "image/jpeg" = apps.imageViewer.desktop;
            "image/webp" = apps.imageViewer.desktop;
            "image/gif" = apps.imageViewer.desktop;
            "application/pdf" = apps.pdf.desktop;
            "inode/directory" = apps.fileManager.desktop;
            "application/zip" = archiveManager;
            "application/x-zip-compressed" = archiveManager;
            "application/x-7z-compressed" = archiveManager;
            "application/vnd.rar" = archiveManager;
            "application/x-rar" = archiveManager;
            "application/x-tar" = archiveManager;
          };
          associations.removed."inode/directory" = [ "kitty-open.desktop" ];
        };
        configFile."xfce4/helpers.rc".text = ''
          TerminalEmulator=${apps.terminal.package}
        '';
        dataFile."xfce4/helpers/${apps.terminal.package}.desktop".text = ''
          [Desktop Entry]
          Version=1.0
          Type=X-XFCE-Helper
          Name=${apps.terminal.package}
          Icon=${apps.terminal.package}
          X-XFCE-Category=TerminalEmulator
          X-XFCE-Binaries=${apps.terminal.package};
          X-XFCE-Commands=${apps.terminal.package};
          X-XFCE-CommandsWithParameter=${apps.terminal.package} -e %s;
        '';
      };
    };
}
