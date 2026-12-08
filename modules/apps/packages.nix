# Aplicativos que apenas instalamos; preferências próprias ficam nos arquivos do app.
{ ... }:
{
  flake.modules.homeManager.applications =
    { pkgs, ... }:
    {
      programs = {
        sioyek.enable = true;
        foot.enable = true;
      };

      home.packages = with pkgs; [
        # Comunicação e contas.
        discord
        protonmail-bridge

        # Navegadores e imagens.
        librewolf
        swayimg

        # Arquivos e utilitários.
        dolphin
        _7zz
        unar
        kdePackages.ark
        gearlever
        keepassxc
        innoextract
        croc
        ntfs3g

        # Diagnóstico.
        wev
        hello
      ];
    };
}
