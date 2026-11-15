# Aplicativos preferidos para abrir links, arquivos, pastas e terminais.
{ ... }:
{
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

      # Abre a entrada instalada do aplicativo, com seus argumentos e integrações.
      # Os argumentos recebidos aqui são arquivos/URLs, não opções da CLI do app.
      launcher =
        name: app:
        pkgs.writeShellScriptBin name ''
          exec ${pkgs.gtk3}/bin/gtk-launch ${lib.escapeShellArg app.desktop} "$@"
        '';
    in
    {
      # Comandos compartilhados entre sessões, atalhos e scripts do usuário.
      home.packages = [
        (launcher "default-browser" apps.browser)
        (launcher "default-terminal" apps.terminal)
        (launcher "default-filemanager" apps.fileManager)
        (launcher "default-musicplayer" apps.musicPlayer)
        (launcher "default-imageviewer" apps.imageViewer)
        (launcher "default-pdf" apps.pdf)

        # Compatibilidade com o KDL editável e gerações anteriores: os aliases
        # usam o mesmo launcher; editar o repositório não quebra a sessão ativa.
        (launcher "niri-browser" apps.browser)
        (launcher "niri-terminal" apps.terminal)
        (launcher "niri-filemanager" apps.fileManager)
        (launcher "niri-musicplayer" apps.musicPlayer)
        (launcher "niri-imageviewer" apps.imageViewer)
      ];

      xdg = {
        # Mantém o arquivo declarativo mesmo se já houver uma cópia local.
        configFile."mimeapps.list".force = true;

        mimeApps = {
          enable = true;
          defaultApplications = {
            # Navegação e documentos.
            "application/xhtml+xml" = apps.browser.desktop;
            "text/html" = apps.browser.desktop;
            "x-scheme-handler/http" = apps.browser.desktop;
            "x-scheme-handler/https" = apps.browser.desktop;
            "application/pdf" = apps.pdf.desktop;

            # Imagens.
            "image/png" = apps.imageViewer.desktop;
            "image/jpeg" = apps.imageViewer.desktop;
            "image/webp" = apps.imageViewer.desktop;
            "image/gif" = apps.imageViewer.desktop;

            # Pastas e arquivos compactados.
            "inode/directory" = apps.fileManager.desktop;
            "application/zip" = archiveManager;
            "application/x-zip-compressed" = archiveManager;
            "application/x-7z-compressed" = archiveManager;
            "application/vnd.rar" = archiveManager;
            "application/x-rar" = archiveManager;
            "application/x-tar" = archiveManager;
          };

          # Evita oferecer o Kitty como gerenciador de arquivos.
          associations.removed."inode/directory" = [ "kitty-open.desktop" ];
        };

        # Compatibilidade Xfce/Exo: preservada para revisão em outro lote.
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
