# Aplicativos preferidos para abrir links, arquivos, pastas e terminais.
{ ... }:
{
  flake.modules.nixos.applications =
    { config, ... }:
    {
      xdg.terminal-exec = {
        enable = true;
        settings.default = [ config.revachol.user.apps.terminal ];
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
      browsers = [
        apps.browser
        apps.secondaryBrowser
      ];
      archiveManager = "org.kde.ark.desktop";

      # Abre a entrada instalada do aplicativo, com seus argumentos e integrações.
      # Os argumentos recebidos aqui são arquivos/URLs, não opções da CLI do app.
      launcher =
        name: desktopId:
        pkgs.writeShellScriptBin name ''
          exec ${pkgs.gtk3}/bin/gtk-launch ${lib.escapeShellArg desktopId} "$@"
        '';
    in
    {
      # Comandos compartilhados entre sessões, atalhos e scripts do usuário.
      home.packages = [
        (launcher "default-browser" apps.browser)
        (launcher "default-terminal" apps.terminal)
        (launcher "default-filemanager" apps.fileManager)
        (launcher "default-musicplayer" apps.mediaPlayer)
        (launcher "default-imageviewer" apps.imageViewer)
        (launcher "default-pdf" apps.pdf)
      ];

      xdg = {
        # Mantém o arquivo declarativo mesmo se já houver uma cópia local.
        configFile."mimeapps.list".force = true;

        mimeApps = {
          enable = true;
          defaultApplications = {
            # Navegação, com o navegador secundário como alternativa.
            "application/xhtml+xml" = browsers;
            "text/html" = browsers;
            "x-scheme-handler/http" = browsers;
            "x-scheme-handler/https" = browsers;

            # Texto, código-fonte e arquivos de configuração.
            "text/plain" = apps.codeEditor;
            "text/x-csrc" = apps.codeEditor;
            "text/x-c++src" = apps.codeEditor;
            "text/x-python" = apps.codeEditor;
            "text/x-shellscript" = apps.codeEditor;
            "text/x-nix" = apps.codeEditor;
            "text/rust" = apps.codeEditor;
            "text/x-go" = apps.codeEditor;
            "text/javascript" = apps.codeEditor;
            "application/json" = apps.codeEditor;
            "application/yaml" = apps.codeEditor;
            "application/toml" = apps.codeEditor;

            # Documentos PDF.
            "application/pdf" = apps.pdf;

            # Imagens.
            "image/png" = apps.imageViewer;
            "image/jpeg" = apps.imageViewer;
            "image/webp" = apps.imageViewer;
            "image/gif" = apps.imageViewer;
            "image/avif" = apps.imageViewer;
            "image/bmp" = apps.imageViewer;
            "image/svg+xml" = apps.imageViewer;
            "image/tiff" = apps.imageViewer;

            # Formatos comuns de áudio e vídeo.
            "audio/aac" = apps.mediaPlayer;
            "audio/flac" = apps.mediaPlayer;
            "audio/mp4" = apps.mediaPlayer;
            "audio/mpeg" = apps.mediaPlayer;
            "audio/ogg" = apps.mediaPlayer;
            "audio/wav" = apps.mediaPlayer;
            "audio/x-wav" = apps.mediaPlayer;
            "video/mp4" = apps.mediaPlayer;
            "video/mpeg" = apps.mediaPlayer;
            "video/ogg" = apps.mediaPlayer;
            "video/quicktime" = apps.mediaPlayer;
            "video/vnd.avi" = apps.mediaPlayer;
            "video/webm" = apps.mediaPlayer;
            "video/x-matroska" = apps.mediaPlayer;

            # Pastas e arquivos compactados.
            "inode/directory" = apps.fileManager;
            "application/zip" = archiveManager;
            "application/x-zip-compressed" = archiveManager;
            "application/x-7z-compressed" = archiveManager;
            "application/vnd.rar" = archiveManager;
            "application/x-rar" = archiveManager;
            "application/x-tar" = archiveManager;
          };
        };
      };
    };
}
