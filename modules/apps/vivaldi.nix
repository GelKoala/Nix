# Vivaldi: instalação e preferências pelo Home Manager.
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

        # Usa o GNOME Keyring disponível na sessão.
        "--password-store=gnome-libsecret"
      ];
    };
  };
}
