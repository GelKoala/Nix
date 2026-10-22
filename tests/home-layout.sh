set -euo pipefail

fixture_home=$1
activation_script=$2
fixture_state="$fixture_home/.local/state"
fixture_backup="$fixture_state/revachol/legacy"

run() { "$@"; }
migrate() { source "$activation_script"; }

mkdir -p "$fixture_home"
printf 'original git config\n' > "$fixture_home/.gitconfig"
printf 'original zsh config\n' > "$fixture_home/.zshrc"
printf 'python history\n' > "$fixture_home/.python_history"
printf 'zsh history\n' > "$fixture_home/.zsh_history"

migrate
test ! -e "$fixture_home/.gitconfig"
test ! -e "$fixture_home/.zshrc"
test "$(cat "$fixture_backup/.gitconfig")" = 'original git config'
test "$(cat "$fixture_backup/.zshrc")" = 'original zsh config'
test "$(stat -c '%a' "$fixture_backup")" = 700
cmp "$fixture_home/.python_history" "$fixture_state/python/history"
cmp "$fixture_home/.zsh_history" "$fixture_state/zsh/history"

# Rebuilds preserve new history and existing backups.
printf 'new zsh history\n' > "$fixture_state/zsh/history"
migrate
test "$(cat "$fixture_state/zsh/history")" = 'new zsh history'
test "$(cat "$fixture_backup/.gitconfig")" = 'original git config'

# A recreated legacy file gets its own backup without losing the first one.
printf 'second git config\n' > "$fixture_home/.gitconfig"
migrate
test "$(cat "$fixture_backup/.gitconfig")" = 'second git config'
test "$(cat "$fixture_backup/.gitconfig.~1~")" = 'original git config'

# Links owned by another configuration are left in place.
ln -s "$fixture_backup/.gitconfig" "$fixture_home/.gitconfig"
migrate
test -L "$fixture_home/.gitconfig"
