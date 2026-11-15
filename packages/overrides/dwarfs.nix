final: prev: {
  # Scope the workaround to the affected package, not a nixpkgs commit: updating
  # unrelated inputs must not silently drop it. Revisit on a dwarfs version bump;
  # if upstream backports the fix, patch application fails before compilation.
  dwarfs =
    if
      prev.dwarfs.version == "0.15.8"
      && prev.stdenv.hostPlatform.system == "x86_64-linux"
    then
      prev.dwarfs.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [ ./revachol-dwarfs-cleanup.patch ];
        checkPhase = ''
          runHook preCheck
          ctest --parallel 1 --output-on-failure
          runHook postCheck
        '';
      })
    else
      prev.dwarfs;
}
