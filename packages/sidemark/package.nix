{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  makeWrapper,
  wrapGAppsHook4,
  gobject-introspection,
  python3,
  gtk4,
  libadwaita,
  gtksourceview5,
  adwaita-icon-theme,
  dejavu_fonts,
}:

let
  pythonEnv = python3.withPackages (
    ps: with ps; [
      pygobject3
      pymupdf
      numpy
      pycairo
    ]
  );
in
stdenvNoCC.mkDerivation {
  pname = "sidemark";
  version = "0.6.0-unstable-2026-09-11";

  src = fetchFromGitHub {
    owner = "brokkoli71";
    repo = "sidemark";
    rev = "dfde430bc366c438d69933b72d659ad8760413bb";
    hash = "sha256-QRivYkMFX7t3/dKS+A+qgrkAu8DF7fJ8xVQBP15O2Eg=";
  };

  patches = [ ./sidemark-theme.patch ];

  nativeBuildInputs = [
    gobject-introspection
    makeWrapper
    wrapGAppsHook4
  ];

  buildInputs = [
    gtk4
    libadwaita
    gtksourceview5
    adwaita-icon-theme
  ];

  dontConfigure = true;
  dontBuild = true;

  postPatch = ''
    substituteInPlace sidemark.py \
      --replace-fail 'False: ("/usr/share/fonts/TTF/DejaVuSans.ttf",' \
        'False: ("${dejavu_fonts}/share/fonts/truetype/DejaVuSans.ttf",' \
      --replace-fail 'True: ("/usr/share/fonts/TTF/DejaVuSans-Bold.ttf",' \
        'True: ("${dejavu_fonts}/share/fonts/truetype/DejaVuSans-Bold.ttf",'
  '';

  installPhase = ''
    runHook preInstall

    install -Dm755 sidemark.py $out/share/sidemark/sidemark.py
    install -Dm644 de.hspitz.sidemark.desktop \
      $out/share/applications/de.hspitz.sidemark.desktop
    install -Dm644 icon.svg \
      $out/share/icons/hicolor/scalable/apps/de.hspitz.sidemark.svg
    install -Dm644 extras/sidemark.bash \
      $out/share/bash-completion/completions/sidemark
    install -Dm644 extras/sidemark_recent.lua \
      $out/share/sidemark/extras/sidemark_recent.lua

    cp -r web $out/share/sidemark/web
    rm -rf \
      $out/share/sidemark/web/test \
      $out/share/sidemark/web/node_modules \
      $out/share/sidemark/web/dist \
      $out/share/sidemark/web/package.json \
      $out/share/sidemark/web/package-lock.json

    printf '%s\n' \
      '{' \
      '  "commit": "dfde430",' \
      '  "dirty": 0,' \
      '  "built": null,' \
      '  "by": "Nix"' \
      '}' > $out/share/sidemark/build.json

    makeWrapper ${pythonEnv.interpreter} $out/bin/sidemark \
      --add-flags "$out/share/sidemark/sidemark.py"

    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck

    mkdir -p "$TMPDIR/config/sidemark"
    printf '%s\n' \
      'background = "#101010"' \
      'foreground = "#eeeeee"' \
      'accent = "#123456"' \
      'color1 = "#aa0000"' \
      > "$TMPDIR/config/sidemark/theme.toml"
    HOME="$TMPDIR" XDG_CONFIG_HOME="$TMPDIR/config" \
      ${pythonEnv.interpreter} -c 'import runpy, sys; module = runpy.run_path(sys.argv[1], run_name="sidemark"); theme = module["_load_theme"](); assert theme["background"] == "#101010"; assert theme["foreground"] == "#eeeeee"; assert theme["accent"] == "#123456"; assert theme["color1"] == "#aa0000"' \
      "$out/share/sidemark/sidemark.py"

    if HOME="$TMPDIR" XDG_CACHE_HOME="$TMPDIR/cache" \
      $out/bin/sidemark "$TMPDIR/does-not-exist.pdf" \
      > "$TMPDIR/runtime-check.log" 2>&1; then
      echo "sidemark unexpectedly accepted a missing PDF" >&2
      exit 1
    fi
    grep -Fq "File not found:" "$TMPDIR/runtime-check.log"

    runHook postInstallCheck
  '';

  meta = {
    description = "PDF annotator with a live Markdown notes panel";
    homepage = "https://github.com/brokkoli71/sidemark";
    license = lib.licenses.mit;
    mainProgram = "sidemark";
    platforms = lib.platforms.linux;
  };
}
