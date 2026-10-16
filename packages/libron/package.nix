{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "libron";
  version = "0.31";

  src = fetchurl {
    url = "https://github.com/nicoverbruggen/libron/releases/download/v${finalAttrs.version}/Libron.zip";
    hash = "sha256-zpo1W0axHCy+FY6RSe4To/qBPKKGYdh4cj1y9HcyQDM=";
  };

  nativeBuildInputs = [ unzip ];
  sourceRoot = ".";
  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm644 -t "$out/share/fonts/truetype" Libron-*.ttf
    runHook postInstall
  '';

  meta = {
    description = "Serif font optimized for digital reading and e-readers";
    homepage = "https://github.com/nicoverbruggen/libron";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
  };
})
