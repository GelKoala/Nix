{ ... }:
{
  flake.modules.nixos.devices =
    { config, ... }:
    {
      hardware = {
        bluetooth.enable = true;
        # Expõe os dispositivos I²C; o grupo abaixo permite o acesso pelo usuário.
        i2c.enable = true;
      };

      users.users.${config.revachol.user.username}.extraGroups = [ "i2c" ];

      services = {
        # Layout gráfico; o teclado do console é configurado na base do sistema.
        xserver.xkb = {
          layout = "br";
          variant = "";
        };
        # Estado de bateria e perfis de energia para os ambientes gráficos.
        upower.enable = true;
        power-profiles-daemon.enable = true;
        printing.enable = true;
        # Mantém mouse e touchpad sem aceleração de movimento.
        libinput = {
          enable = true;
          mouse = {
            accelProfile = "flat";
            accelSpeed = "0";
          };
          touchpad = {
            accelProfile = "flat";
            accelSpeed = "0";
          };
        };
      };
    };
}
