#!/usr/bin/env bash
#
# WalOS - constroi o repositorio local [walos] (piloto: so walos-icons).
# Roda em container Arch (nao precisa de Arch no host), igual ao
# build-docker.sh. Os artefatos (pacote + walos.db.tar.gz) ficam em
# repo/ e sao copiados para dentro do ISO pelo build.sh se existirem.
#
# Uso: ./repo/build-repo.sh
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOCKER="${DOCKER:-docker}"
TTY=""
[ -t 0 ] && TTY="-it"

command -v "$DOCKER" >/dev/null 2>&1 || {
    echo "erro: $DOCKER nao encontrado. Instale o docker ou rode em um Arch/CachyOS: cd repo && makepkg && repo-add walos.db.tar.gz walos-icons-*.pkg.tar.zst" >&2
    exit 1
}

# shellcheck disable=SC2086
"$DOCKER" run --rm $TTY --hostname walos-repo \
    -v "$PROJECT_DIR:/walos" -w /walos/repo \
    archlinux:latest bash -lc '
        set -euo pipefail
        pacman -Sy --noconfirm sudo base-devel pacman-contrib hicolor-icon-theme >/dev/null
        id builder >/dev/null 2>&1 || useradd -m -u 1000 builder
        echo "builder ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/builder
        su builder -c "cd /walos/repo && makepkg --noconfirm --clean"
        su builder -c "cd /walos/repo && repo-add walos.db.tar.gz walos-icons-*.pkg.tar.zst"
        ls -lh /walos/repo/*.pkg.tar.zst /walos/repo/walos.db.tar.gz
    '

echo "==> Repositorio [walos] pronto em: $PROJECT_DIR/repo"
echo "    Para embutir na ISO, rode agora: CLEAN=1 ./build-docker.sh"
