final: prev: {
  # qimgv 1.0.3-unstable-2026-01-19: Qt espera o identificador sem .desktop.
  # Rever quando o upstream corrigir setDesktopFileName; a substituição deve
  # falhar se o trecho mudar, para exigir revisão antes de compilar.
  qimgv = prev.qimgv.overrideAttrs (oldAttrs: {
    postPatch = (oldAttrs.postPatch or "") + ''
      substituteInPlace qimgv/main.cpp \
        --replace-fail 'QGuiApplication::setDesktopFileName(QCoreApplication::applicationName() + ".desktop");' \
                  'QGuiApplication::setDesktopFileName(QCoreApplication::applicationName());'
    '';
  });
}
