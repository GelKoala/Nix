{ ... }:
{
  flake.modules.homeManager.study =
    { pkgs, ... }:
    {
      programs.sioyek = {
        enable = true;
        package = pkgs.sioyek;
      };

      home.packages = with pkgs; [
        (obsidian.overrideAttrs (old: {
          nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ makeWrapper ];
          postFixup = (old.postFixup or "") + ''
            wrapProgram "$out/bin/obsidian" \
              --prefix LD_LIBRARY_PATH : "${
                lib.makeLibraryPath [
                  stdenv.cc.cc.lib
                  fontconfig
                ]
              }"
          '';
        }))
        zed-editor
        siyuan
        speedcrunch
        xournalpp
        anki
        sidemark
        zathura
        quicksand
      ];

    };
}
