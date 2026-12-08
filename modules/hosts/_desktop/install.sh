if [[ $# == 1 && $1 == --help ]]; then
  printf '%s\n' \
    'Instala o desktop Revachol a partir do NixOS live em UEFI.' \
    'Monte a raiz em /mnt, a EFI em /mnt/boot e o disco de dados em /mnt/storage.'
  exit 0
fi

if (( $# != 0 )); then
  printf '%s\n' 'O instalador usa /mnt, /mnt/boot e /mnt/storage e não recebe argumentos.' >&2
  exit 2
fi

if (( EUID != 0 )); then
  printf '%s\n' 'Execute o instalador com sudo a partir do NixOS live.' >&2
  exit 1
fi

if [[ -z $revision ]]; then
  printf '%s\n' 'Execute o instalador a partir de uma revisão publicada no GitHub.' >&2
  exit 1
fi

for tool in nixos-generate-config nixos-install nixos-enter; do
  if ! command -v "$tool" >/dev/null; then
    printf 'Ferramenta ausente no ambiente live: %s\n' "$tool" >&2
    exit 1
  fi
done

if [[ ! -d /sys/firmware/efi ]]; then
  printf '%s\n' 'Inicie o NixOS live em modo UEFI para instalar o systemd-boot.' >&2
  exit 1
fi

for mount_path in /mnt /mnt/boot /mnt/storage; do
  if ! mountpoint -q -- "$mount_path"; then
    printf 'Monte a partição correspondente em %s antes de instalar.\n' "$mount_path" >&2
    exit 1
  fi
done

if [[ $(findmnt --mountpoint /mnt/boot --noheadings --output FSTYPE) != vfat ]]; then
  printf '%s\n' 'Monte a partição EFI formatada em FAT em /mnt/boot.' >&2
  exit 1
fi

if [[ -e /mnt$config_directory || -L /mnt$config_directory ]]; then
  printf 'Já existe uma cópia em /mnt%s. Preserve-a antes de usar o instalador.\n' "$config_directory" >&2
  exit 1
fi

work=$(mktemp -d /mnt/.revachol-install.XXXXXXXX)
trap 'rm -rf -- "$work"' EXIT
checkout="$work/repo"

git clone -- https://github.com/GelKoala/Nix.git "$checkout"
if [[ $(git -C "$checkout" rev-parse HEAD) != "$revision" ]]; then
  git -C "$checkout" checkout --detach "$revision"
fi

nixos-generate-config --root /mnt --show-hardware-config > "$checkout/modules/hosts/_desktop/hardware.local.nix"

# path: inclui o arquivo local de hardware, que fica fora do Git.
nixos-install --root /mnt --no-root-passwd --no-write-lock-file --flake "path:$checkout#desktop"

prepare_desktop=$(cat <<'BASH'
export PATH=/nix/var/nix/profiles/system/sw/bin
login=$1
checkout=$2
config_directory=$3
group=$(id -gn -- "$login")

for directory in /storage/{Jogos,Projetos,Media,Estudo}; do
  if [[ ! -d $directory ]]; then
    install -d -m 0755 -o "$login" -g "$group" -- "$directory"
  fi
done

passwd "$login"
chown -hR -- "$login:$group" "$checkout"
mv -T --update=none-fail -- "$checkout" "$config_directory"
BASH
)
nixos-enter --root /mnt -- /nix/var/nix/profiles/system/sw/bin/bash -euc "$prepare_desktop" \
  revachol-install "$login" "${checkout#/mnt}" "$config_directory"
