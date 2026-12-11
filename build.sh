#!/usr/bin/env bash
#
# WalOS - build do ISO
#
# Requisitos:
#   - Arch Linux ou CachyOS (ou container Arch com --privileged)
#   - root
#   - internet
#
# Uso:
#   sudo ./build.sh              # build normal
#   sudo CLEAN=1 ./build.sh      # apaga work/ antes
#   sudo REGEN_ASSETS=1 ./build.sh  # regenera icones/wallpapers (precisa Pillow)
#
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ISO_PROFILE="$PROJECT_DIR/iso"
WORK_DIR="${WORK_DIR:-$PROJECT_DIR/work}"
OUT_DIR="${OUT_DIR:-$PROJECT_DIR/out}"
CACHYOS_BASE="https://mirror.cachyos.org/repo/x86_64/cachyos"

msg()  { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\n\033[1;33m[aviso]\033[0m %s\n' "$*" >&2; }
die()  { printf '\n\033[1;31m[erro]\033[0m %s\n' "$*" >&2; exit 1; }

# --------------------------------------------------------------------------
# Pre-condicoes
# --------------------------------------------------------------------------
[ "$(id -u)" -eq 0 ] || die "execute como root: sudo $0"
command -v pacman >/dev/null 2>&1 || die "este script precisa de um host Arch/CachyOS (pacman)"
[ -f /etc/arch-release ] || warn "host nao parece ser Arch Linux; continuando mesmo assim"

# --------------------------------------------------------------------------
# Dependencias do build
# --------------------------------------------------------------------------
msg "Verificando dependencias do host..."
# grub: o mkarchiso exige grub-install no host p/ o perfil uefi.grub
pacman -Sy --needed --noconfirm archiso squashfs-tools libisoburn mtools dosfstools e2fsprogs grub

# --------------------------------------------------------------------------
# Repositorio CachyOS no host (necessario para o pacman.conf do perfil)
# --------------------------------------------------------------------------
ensure_cachyos_host() {
    if [ -f /etc/pacman.d/cachyos-mirrorlist ]; then
        msg "Repositorio CachyOS ja configurado no host."
        return 0
    fi

    msg "Instalando cachyos-keyring e mirrorlists no host..."
    local tmp
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' RETURN

    local listing
    listing="$(curl -fsSL "$CACHYOS_BASE/")" || die "nao foi possivel acessar $CACHYOS_BASE"

    local pkg f
    for pkg in cachyos-keyring cachyos-mirrorlist cachyos-v3-mirrorlist cachyos-v4-mirrorlist; do
        f="$(printf '%s\n' "$listing" \
            | grep -oE "href=\"${pkg}-[^\"]+\.pkg\.tar\.zst\"" \
            | sed 's/^href="//; s/"$//' \
            | sort -V | tail -n1)"
        [ -n "$f" ] || die "pacote $pkg nao encontrado no mirror CachyOS"
        curl -fL --retry 3 -o "$tmp/$f" "$CACHYOS_BASE/$f" \
            || die "falha ao baixar $f"
    done
    pacman -U --noconfirm "$tmp"/*.pkg.tar.zst

    if ! grep -q '^\[cachyos\]' /etc/pacman.conf; then
        cp -a /etc/pacman.conf "/etc/pacman.conf.walos-build.bak"
        {
            printf '\n# Repositorio adicionado pelo build do WalOS\n'
            printf '[cachyos]\nInclude = /etc/pacman.d/cachyos-mirrorlist\n'
        } >> /etc/pacman.conf
        msg "Bloco [cachyos] adicionado ao /etc/pacman.conf (backup em /etc/pacman.conf.walos-build.bak)."
    fi
}
ensure_cachyos_host

# --------------------------------------------------------------------------
# Assets (opcional)
# --------------------------------------------------------------------------
if [ "${REGEN_ASSETS:-0}" = "1" ]; then
    msg "Regenerando assets com tools/make-assets.py..."
    python3 "$PROJECT_DIR/tools/make-assets.py" || die "falha ao gerar assets (Pillow instalado?)"
fi

# --------------------------------------------------------------------------
# Repositorio local [walos] (piloto: walos-icons)
# Se os artefatos existirem em repo/ (gerados por repo/build-repo.sh),
# copia para dentro do airootfs; o customize registra [walos] no
# pacman.conf do alvo somente se o banco estiver la.
# --------------------------------------------------------------------------
if [ -f "$PROJECT_DIR/repo/walos.db.tar.gz" ]; then
    msg "Incluindo repositorio local [walos] no ISO..."
    mkdir -p "$PROJECT_DIR/iso/airootfs/usr/share/walos/repo"
    cp -a "$PROJECT_DIR"/repo/walos.db.tar.gz \
          "$PROJECT_DIR"/repo/walos.files.tar.gz \
          "$PROJECT_DIR"/repo/walos-icons-*.pkg.tar.zst \
          "$PROJECT_DIR/iso/airootfs/usr/share/walos/repo/" 2>/dev/null || true
    # Assinaturas (necessárias para o SigLevel=Required do [walos],
    # inclusive na cópia local file:// embutida)
    cp -a "$PROJECT_DIR"/repo/*.sig \
          "$PROJECT_DIR/iso/airootfs/usr/share/walos/repo/" 2>/dev/null || true
fi

# --------------------------------------------------------------------------
# Build
# --------------------------------------------------------------------------
if [ "${CLEAN:-0}" = "1" ]; then
    msg "Limpando $WORK_DIR ..."
    rm -rf "$WORK_DIR"
fi

mkdir -p "$WORK_DIR" "$OUT_DIR"

msg "Iniciando mkarchiso (isso demora; o log completo fica em $WORK_DIR)..."
mkarchiso -v -w "$WORK_DIR" -o "$OUT_DIR" "$ISO_PROFILE"

msg "Build concluido."
ls -lh "$OUT_DIR"/walos-*.iso 2>/dev/null || find "$OUT_DIR" -maxdepth 1 -name '*.iso' -ls
