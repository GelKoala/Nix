final: prev: {
  liborbispkg-pkgtool = prev.liborbispkg-pkgtool.overrideAttrs (oldAttrs: {
    postPatch = (oldAttrs.postPatch or "") + ''
      # DeflateStream.Read can return partial sectors on .NET 6 and newer.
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
