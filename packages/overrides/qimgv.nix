final: prev: {
  qimgv = prev.qimgv.overrideAttrs (oldAttrs: {
    postPatch = (oldAttrs.postPatch or "") + ''
      substituteInPlace qimgv/main.cpp \
        --replace 'QGuiApplication::setDesktopFileName(QCoreApplication::applicationName() + ".desktop");' \
                  'QGuiApplication::setDesktopFileName(QCoreApplication::applicationName());'
    '';
  });
}
