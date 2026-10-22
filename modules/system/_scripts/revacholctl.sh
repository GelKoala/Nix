set -euo pipefail

repo=${REVACHOL_DIR:?REVACHOL_DIR is required}
host=${REVACHOL_HOST:?REVACHOL_HOST is required}
flake="path:$repo"
build_link="${XDG_STATE_HOME:-$HOME/.local/state}/revachol/system"
action=${1:-help}
if (( $# > 0 )); then
  shift
fi

case "$action" in
  fmt)
    cd "$repo"
    exec nix fmt -- "$@"
    ;;
  check)
    exec nix flake check --no-write-lock-file "$flake" "$@"
    ;;
  build)
    mkdir -p -- "${build_link%/*}"
    exec nix build --no-write-lock-file \
      "$flake#nixosConfigurations.$host.config.system.build.toplevel" \
      --out-link "$build_link" "$@"
    ;;
  diff)
    mkdir -p -- "${build_link%/*}"
    nix build --no-write-lock-file \
      "$flake#nixosConfigurations.$host.config.system.build.toplevel" \
      --out-link "$build_link" "$@"
    exec nix store diff-closures /run/current-system "$build_link"
    ;;
  switch|boot)
    exec sudo nixos-rebuild "$action" --flake "$flake#$host" "$@"
    ;;
  update)
    exec nix flake update --flake "$repo" "$@"
    ;;
  status)
    exec git -C "$repo" status --short --branch "$@"
    ;;
  help|-h|--help)
    cat <<'HELP'
Uso: revacholctl <comando> [argumentos]

  fmt       Formatar os arquivos Nix
  check     Avaliar a flake e executar as verificações
  build     Construir o sistema sem ativar
  diff      Construir e comparar com o sistema em execução
  boot      Preparar a nova geração para o próximo boot
  switch    Construir e ativar a configuração
  update    Atualizar inputs (aceita nomes de inputs)
  status    Mostrar as alterações no Git

REVACHOL_DIR e REVACHOL_HOST permitem escolher outra cópia ou máquina.
HELP
    ;;
  *)
    printf 'Comando desconhecido: %s\nUse revacholctl help.\n' "$action" >&2
    exit 2
    ;;
esac
