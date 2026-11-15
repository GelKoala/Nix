final: prev: {
  gearlever =
    let
      appimageOffset = final.writeTextFile {
        name = "gearlever-appimage-offset";
        destination = "/bin/get_appimage_offset";
        executable = true;
        text = ''
          #!${final.python3}/bin/python3
          import struct
          import sys

          with open(sys.argv[1], "rb") as image:
              header = image.read(64)
          if header[:4] != b"\x7fELF" or header[5] not in (1, 2):
              raise SystemExit("Invalid ELF AppImage")
          endian = "<" if header[5] == 1 else ">"
          if header[4] == 2:
              section_offset = struct.unpack_from(endian + "Q", header, 40)[0]
              entry_size, count = struct.unpack_from(endian + "HH", header, 58)
          elif header[4] == 1:
              section_offset = struct.unpack_from(endian + "I", header, 32)[0]
              entry_size, count = struct.unpack_from(endian + "HH", header, 46)
          else:
              raise SystemExit("Unsupported ELF class")
          print(section_offset + entry_size * count)
        '';
      };
    in
    prev.gearlever.overrideAttrs (oldAttrs: {
      postPatch = (oldAttrs.postPatch or "") + ''
        substituteInPlace src/providers/AppImageProvider.py \
          --replace-fail '        result = ExtractedAppImage()' \
          '        if desktop_entry is None:
                    desktop_path = os.path.join(tmp_folder.get_path(), "app.desktop")
                    fallback_name = el.name.replace("\n", " ").replace("\r", " ")
                    with open(desktop_path, "w", encoding="utf-8") as desktop:
                        desktop.write("[Desktop Entry]\nType=Application\n")
                        desktop.write("Name=" + fallback_name + "\n")
                        desktop.write("Exec=AppRun\nIcon=application-x-executable\nTerminal=false\nCategories=Utility;\n")
                    desktop_file = Gio.File.new_for_path(desktop_path)
                    desktop_entry = DesktopEntry(desktop_path)

                result = ExtractedAppImage()'
        python3 -c 'import ast; from pathlib import Path; ast.parse(Path("src/providers/AppImageProvider.py").read_text())'
      '';
      # Needed by Gear Lever's unsquashfs fallback when 7zz misdetects the image.
      makeWrapperArgs = (oldAttrs.makeWrapperArgs or [ ]) ++ [
        "--prefix"
        "PATH"
        ":"
        "${appimageOffset}/bin"
      ];
    });
}
