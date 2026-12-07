# Helium: navegador e integração com o KeePassXC.
{ inputs, ... }:
{
  flake.modules.homeManager.applications =
    { pkgs, ... }:
    {
      home.packages = [ inputs.helium.packages.${pkgs.stdenv.hostPlatform.system}.default ];

      # Helium procura os hosts de mensagens no próprio diretório de configuração.
      xdg.configFile."net.imput.helium/NativeMessagingHosts/org.keepassxc.keepassxc_browser.json".source =
        "${pkgs.keepassxc}/etc/chromium/native-messaging-hosts/org.keepassxc.keepassxc_browser.json";
    };
}
