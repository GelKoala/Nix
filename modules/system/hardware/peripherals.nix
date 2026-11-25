{ ... }:
{
  flake.modules.nixos.desktop-peripherals =
    { pkgs, ... }:
    {
      hardware.opentabletdriver.enable = true;
      # Ordena o início do driver após o alvo da sessão gráfica do usuário.
      systemd.user.services.opentabletdriver.after = [ "graphical-session.target" ];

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
