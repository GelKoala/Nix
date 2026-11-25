{ ... }:
{
  flake.modules.nixos.desktop-peripherals =
    { pkgs, ... }:
    {
      hardware.opentabletdriver.enable = true;
      # Ordena o início do driver após o alvo da sessão gráfica do usuário.
      systemd.user.services.opentabletdriver.after = [ "graphical-session.target" ];

      # Mapeamentos SDL por GUID para o EasySMX e o DualShock 4 (USB e Bluetooth).
      environment.sessionVariables.SDL_GAMECONTROLLERCONFIG_FILE = toString (
        pkgs.writeText "gamecontrollerdb.txt" ''
          03006eacc11100000191000011010000,EasySMX,platform:Linux,a:b2,b:b1,x:b3,y:b0,back:b8,start:b9,leftshoulder:b4,rightshoulder:b5,leftstick:b10,rightstick:b11,leftx:a0,lefty:a1,rightx:a2,righty:a3,lefttrigger:b6,righttrigger:b7,dpup:h0.1,dpleft:h0.8,dpdown:h0.4,dpright:h0.2,
          03008fe54c050000cc09000000016800,PS4 Controller,platform:Linux,a:b0,b:b1,x:b2,y:b3,back:b4,start:b6,guide:b5,leftshoulder:b9,rightshoulder:b10,leftstick:b7,rightstick:b8,leftx:a0,lefty:a1,rightx:a2,righty:a3,lefttrigger:a4,righttrigger:a5,dpup:h0.1,dpleft:h0.8,dpdown:h0.4,dpright:h0.2,touchpad:b11,
          05008fe54c050000cc09000000006800,PS4 Controller,platform:Linux,a:b0,b:b1,x:b2,y:b3,back:b4,start:b6,guide:b11,leftshoulder:b9,rightshoulder:b10,leftstick:b7,rightstick:b8,leftx:a0,lefty:a1,rightx:a2,righty:a3,lefttrigger:a4,righttrigger:a5,dpup:h0.1,dpleft:h0.8,dpdown:h0.4,dpright:h0.2,
        ''
      );

      # Acesso ao hidraw do Delux M900 Mini Pro para o usuário da sessão local.
      # O pacote instala a regra em /lib/udev/rules.d, lida pelo udev do sistema.
      services.udev.packages = [
        (pkgs.writeTextFile {
          name = "delux-m900mini-pro-udev-rules";
          destination = "/lib/udev/rules.d/60-delux-m900mini-pro.rules";
          text = ''
            KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="1d57", ATTRS{idProduct}=="fa65", MODE="0660", TAG+="uaccess"
          '';
        })
      ];
    };
}
