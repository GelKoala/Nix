# Vivaldi: módulo nativo do Home Manager, com as mesmas preferências nas sessões.
{ ... }:
{
  flake.modules.homeManager.applications = {
    # O módulo instala o navegador e aplica os argumentos, sem fixar uma versão.
    programs.vivaldi = {
      enable = true;

      commandLineArgs = [
        # Integração gráfica existente.
        "--ozone-platform-hint=auto"
        "--enable-features=UseOzonePlatform,WaylandWindowDecorations,VaapiVideoDecodeLinuxGL"

        # Usa o GNOME Keyring tanto no Niri quanto no Plasma.
        "--password-store=gnome-libsecret"
      ];
    };
  };
}
