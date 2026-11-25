final: prev: {
  # DwarFS 0.15.8 em x86_64-linux: tenta encerrar a thread de extração mesmo
  # quando close() falha. Rever o patch e os testes ao mudar a versão.
  # A condição depende do pacote afetado; não de commits do nixpkgs inteiro.
  dwarfs =
    if prev.dwarfs.version == "0.15.8" && prev.stdenv.hostPlatform.system == "x86_64-linux" then
      prev.dwarfs.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [ ./revachol-dwarfs-cleanup.patch ];
        # Serializa somente os testes deste pacote, preservando os hooks.
        # Compilação e demais builds continuam usando os recursos do Nix.
        checkPhase = ''
          runHook preCheck
          ctest --parallel 1 --output-on-failure
          runHook postCheck
        '';
      })
    else
      prev.dwarfs;
}
