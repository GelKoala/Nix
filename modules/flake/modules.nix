{ inputs, ... }:
{
  # Habilita flake.modules.nixos e flake.modules.homeManager no flake-parts.
  # Declarar um recurso aqui não o ativa: a composição do host faz essa seleção.
  imports = [ inputs.flake-parts.flakeModules.modules ];
}
