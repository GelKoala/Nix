final: prev: {
  github-desktop = prev.github-desktop.overrideAttrs (oldAttrs: {
    patches = (oldAttrs.patches or [ ]) ++ [ ./github-desktop-linux-protocol.patch ];
    postInstall = (oldAttrs.postInstall or "") + ''
      # Dugite expects the templates beside its embedded Git executable.
      mkdir -p "$out/share/github-desktop/resources/app/git/share/git-core"
      ln -s ${final.git}/share/git-core/templates \
        "$out/share/github-desktop/resources/app/git/share/git-core/templates"
    '';
  });
}
