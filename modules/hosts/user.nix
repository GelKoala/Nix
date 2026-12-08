{ ... }:
{
  revachol.inventory.user = {
    # Identidade compartilhada pelas máquinas pessoais.
    username = "gelkola";
    name = "GelKola";

    git = {
      name = "GelKoala";
      email = "GelKola@proton.me";
    };

    # Aplicativos padrão para os atalhos e as associações de arquivos.
    # Use o identificador da entrada .desktop instalada pelo aplicativo.
    # A instalação e as preferências de cada app ficam em modules/apps.
    apps = {
      browser = "helium.desktop";
      secondaryBrowser = "librewolf.desktop";
      fileManager = "dev.noctalia.luciole.desktop";
      codeEditor = "dev.zed.Zed.desktop";
      pdf = "sioyek.desktop";
      imageViewer = "swayimg.desktop";
      mediaPlayer = "mpv.desktop";
      terminal = "foot.desktop";
    };
  };
}
