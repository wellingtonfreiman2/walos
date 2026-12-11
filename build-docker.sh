#!/usr/bin/env bash
#
# WalOS - build do ISO em container Arch (nao precisa de Arch no host)
#
# Requisitos: docker ou podman instalado; acesso ao daemon.
# O container roda com --privileged porque o mkarchiso precisa montar
# loop devices e criar a imagem squashfs.
#
# Uso:
#   ./build-docker.sh
#   DOCKER=docker CLEAN=1 ./build-docker.sh
#
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOCKER="${DOCKER:-docker}"
IMAGE="${IMAGE:-archlinux:latest}"

msg() { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }

command -v "$DOCKER" >/dev/null 2>&1 || {
    echo "erro: $DOCKER nao encontrado. Instale o docker ou use ./build.sh em um Arch/CachyOS." >&2
    exit 1
}

msg "Imagem: $IMAGE"
msg "Projeto: $PROJECT_DIR"

"$DOCKER" run --rm -it \
    --privileged \
    --hostname walos-build \
    -e CLEAN="${CLEAN:-0}" \
    -v "$PROJECT_DIR:/walos" \
    -w /walos \
    "$IMAGE" \
    bash -lc '
        set -euo pipefail
        pacman-key --init >/dev/null 2>&1 || true
        pacman-key --populate archlinux >/dev/null 2>&1 || true
        pacman -Sy --noconfirm archiso squashfs-tools libisoburn mtools dosfstools e2fsprogs grub
        ./build.sh
    '

msg "Pronto. ISO(s) em: $PROJECT_DIR/out"
ls -lh "$PROJECT_DIR"/out/*.iso 2>/dev/null || true
