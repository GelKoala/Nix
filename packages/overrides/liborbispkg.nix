final: prev: {
  # LibOrbisPkg 0.3-unstable-2025-11-13: DeflateStream.Read pode preencher
  # apenas parte de um setor no .NET 6+. Repete a leitura até completá-lo.
  # Rever quando o upstream usar uma leitura completa ou um loop equivalente.
  liborbispkg-pkgtool = prev.liborbispkg-pkgtool.overrideAttrs (oldAttrs: {
    postPatch = (oldAttrs.postPatch or "") + ''
      substituteInPlace LibOrbisPkg/PFS/PFSCReader.cs \
        --replace-fail 'ds.Read(output, 0, hdr.BlockSz);' \
        'int total = 0;
        while (total < hdr.BlockSz)
        {
          int count = ds.Read(output, total, hdr.BlockSz - total);
          if (count == 0)
            throw new EndOfStreamException("Incomplete compressed PFS sector");
          total += count;
        }'
    '';
  });
}
