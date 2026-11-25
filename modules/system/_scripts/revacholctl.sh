set -euo pipefail

repo=${REVACHOL_DIR:?REVACHOL_DIR is required}
host=${REVACHOL_HOST:?REVACHOL_HOST is required}
flake="path:$repo"
action=${1:-help}
if (( $# > 0 )); then
  shift
fi

case "$action" in
  fmt)
    cd "$repo"
    exec nix fmt --no-write-lock-file -- "$@"
    ;;
  check)
    exec nix flake check --no-write-lock-file "$flake" "$@"
    ;;
  build|diff)
    # Cada máquina guarda seu próprio resultado fora do repositório.
    if [[ $host == */* || $host == . || $host == .. ]]; then
      printf 'REVACHOL_HOST precisa ser um nome de host, sem caminho: %s\n' "$host" >&2
      exit 2
    fi
    build_link="${XDG_STATE_HOME:-$HOME/.local/state}/revachol/$host/system"
    if [[ -e "$build_link" && ! -L "$build_link" ]]; then
      printf 'Já existe um arquivo ou diretório no caminho reservado ao link do build: %s\n' "$build_link" >&2
      exit 1
    fi
    mkdir -p -- "${build_link%/*}"
    build_command=(
      nix build --no-write-lock-file
      "$flake#nixosConfigurations.$host.config.system.build.toplevel"
      --out-link "$build_link"
    )
    if [[ $action == build ]]; then
      exec "${build_command[@]}" "$@"
    fi

    # A comparação usa a saída desta construção, inclusive com --no-link.
    result=$("${build_command[@]}" --print-out-paths "$@")
    if [[ -z "$result" ]]; then
      exit 0
    fi
    if [[ $result != /nix/store/* || $result == *$'\n'* ]]; then
      printf 'O build precisa retornar um único caminho da Store para a comparação.\n' >&2
      exit 1
    fi
    printf 'Comparando /run/current-system com a construção de %s (%s).\n' "$host" "$result" >&2
    exec nix store diff-closures /run/current-system "$result"
    ;;
  switch|boot)
    exec sudo nixos-rebuild "$action" --no-write-lock-file --flake "$flake#$host" "$@"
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
  diff      Construir o host selecionado e comparar com /run/current-system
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
