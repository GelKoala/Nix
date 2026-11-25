set -euo pipefail

workspace=$1
activation_script=$2
target="$workspace/.pi"

run() { "$@"; }
activate() { source "$activation_script"; }

mkdir -p "$target/skills"
printf 'configuração local\n' > "$target/settings.json"
# Um conflito posterior não pode deixar settings ou outros arquivos alterados.
if (activate); then
  echo 'Pi: a ativação deveria recusar um recurso local' >&2
  exit 1
fi
test "$(cat "$target/settings.json")" = 'configuração local'
test ! -e "$target/settings.json.backup"
test ! -e "$workspace/viz"
rmdir "$target/skills"
printf 'arquivo no lugar de viz\n' > "$workspace/viz"
if (activate); then
  echo 'Pi: a ativação deveria recusar viz como arquivo' >&2
  exit 1
fi
test "$(cat "$target/settings.json")" = 'configuração local'
test ! -e "$target/settings.json.backup"
mv "$workspace/viz" "$workspace/viz-original"

printf 'instruções legadas\n' > "$workspace/legacy-system.md"
ln -s "$workspace/legacy-system.md" "$target/APPEND_SYSTEM.md"
ln -s "$workspace/local-extensions" "$target/extensions"
activate
test -s "$target/settings.json"
cp "$target/settings.json" "$workspace/settings-from-build.json"
test "$(cat "$target/settings.json.backup")" = 'configuração local'
test "$(readlink "$target/extensions.backup")" = "$workspace/local-extensions"
test "$(readlink "$target/APPEND_SYSTEM.md.backup")" = "$workspace/legacy-system.md"
test "$(cat "$workspace/legacy-system.md")" = 'instruções legadas'
for resource in extensions skills agents; do
  test -L "$target/$resource"
  test -d "$target/$resource"
done
test -d "$workspace/viz"

# Repetir uma geração não cria backups extras; edições posteriores são guardadas.
activate
cmp "$workspace/settings-from-build.json" "$target/settings.json"
test ! -e "$target/settings.json.backup.~1~"
printf 'segunda configuração\n' > "$target/settings.json"
activate
cmp "$workspace/settings-from-build.json" "$target/settings.json"
test "$(cat "$target/settings.json.backup")" = 'segunda configuração'
test "$(cat "$target/settings.json.backup.~1~")" = 'configuração local'

# A migração de .pi legado guarda o link inteiro e preserva o destino.
mv "$target" "$workspace/legacy-pi"
ln -s "$workspace/legacy-pi" "$target"
activate
test ! -L "$target"
test "$(readlink "$target.backup")" = "$workspace/legacy-pi"
test -f "$workspace/legacy-pi/settings.json.backup"

# Links de settings também são preservados, sem alterar seu arquivo externo.
mv "$target/settings.json" "$workspace/external-settings.json"
printf 'configuração externa\n' > "$workspace/external-settings.json"
ln -s "$workspace/external-settings.json" "$target/settings.json"
activate
test -L "$target/settings.json.backup"
test "$(cat "$workspace/external-settings.json")" = 'configuração externa'

# O run do Home Manager torna o dry-run inteiramente livre de mutações.
printf 'dry-run local\n' > "$target/settings.json"
run() { printf '%s\n' "$*" > /dev/null; }
activate
test "$(cat "$target/settings.json")" = 'dry-run local'
test -L "$target/settings.json.backup"
test ! -e "$target/settings.json.backup.~1~"
