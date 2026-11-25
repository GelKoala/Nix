final: prev: {
  # GitHub Desktop 3.6.6: recebe URLs de protocolo pelo executável no Linux.
  # Rever quando o upstream tratar esses argumentos também nessa plataforma.
  github-desktop = prev.github-desktop.overrideAttrs (oldAttrs: {
    patches = (oldAttrs.patches or [ ]) ++ [ ./github-desktop-linux-protocol.patch ];
    # O Dugite procura templates ao lado do Git integrado. Rever quando
    # a receita do nixpkgs já preencher esse caminho.
    postInstall = (oldAttrs.postInstall or "") + ''
      mkdir -p "$out/share/github-desktop/resources/app/git/share/git-core"
      ln -s ${final.git}/share/git-core/templates \
        "$out/share/github-desktop/resources/app/git/share/git-core/templates"
    '';
  });
}
