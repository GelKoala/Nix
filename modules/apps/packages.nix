# Aplicativos que apenas instalamos; preferências próprias ficam nos arquivos do app.
{ ... }:
{
  flake.modules.homeManager.applications =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        # Comunicação e contas.
        discord
        protonmail-bridge

        # Navegadores e imagens.
        zen-browser
        geeqie
        qimgv

        # Arquivos e utilitários.
        # Mantém o gerenciador disponível também em uma máquina sem Plasma.
        dolphin
        _7zz
        unar
        kdePackages.ark
        gearlever
        keepassxc
        innoextract
        croc
        ntfs3g

        # Terminal e diagnóstico.
        foot
        wev
        hello
      ];
    };
}
