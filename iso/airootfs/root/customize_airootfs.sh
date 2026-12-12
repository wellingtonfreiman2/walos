#!/usr/bin/env bash
#
# WalOS - ajustes executados dentro do airootfs durante o build do ISO.
#
set -euo pipefail

log() { printf '\n==> [WalOS/customize] %s\n' "$*"; }

# --------------------------------------------------------------------------
# 1. Identidade da midia live
# --------------------------------------------------------------------------
log "Configurando hostname e marca da midia live..."
echo "walos-live" > /etc/hostname
install -d -m 755 /etc/walos
date -Iseconds > /etc/walos/live-media

# --------------------------------------------------------------------------
# 2. Usuario live (UID 999 deixa o UID 1000 livre para o usuario real)
# --------------------------------------------------------------------------
log "Criando usuario live 'walos' (UID 999)..."
if ! id -u walos >/dev/null 2>&1; then
    useradd -m -u 999 \
        -G wheel,audio,video,optical,storage,network,rfkill,power,users \
        -s /bin/bash walos
fi
# senha vazia; o acesso e por autologin no SDDM
passwd -d walos >/dev/null 2>&1 || true

install -d -m 755 /etc/sudoers.d
chown root:root /etc/sudoers.d/10-walos-live
chmod 440 /etc/sudoers.d/10-walos-live

# Garante o esqueleto (tema, autostart) na home do usuario live
if [ -d /etc/skel ]; then
    cp -aT /etc/skel/. /home/walos/ 2>/dev/null || true
fi
chown -R 999:999 /home/walos 2>/dev/null || true
chmod 0750 /home/walos 2>/dev/null || true

# --------------------------------------------------------------------------
# 3. Locale / teclado / fuso
# --------------------------------------------------------------------------
log "Gerando locale pt_BR.UTF-8 e configurando teclado/fuso..."
if [ -f /etc/locale.gen ]; then
    sed -i 's/^#\s*\(pt_BR\.UTF-8\)/\1/' /etc/locale.gen
fi
locale-gen >/dev/null 2>&1 || true

ln -sf /usr/share/zoneinfo/America/Bahia /etc/localtime
hwclock --systohc >/dev/null 2>&1 || true

# --------------------------------------------------------------------------
# 4. Servicos da sessao live
# --------------------------------------------------------------------------
log "Habilitando servicos..."
for unit in NetworkManager.service sddm.service bluetooth.service \
            systemd-timesyncd.service fstrim.timer pci-latency.service; do
    systemctl enable "$unit" >/dev/null 2>&1 || true
done
systemctl set-default graphical.target >/dev/null 2>&1 || true

# O live nao deve suspender/hibernar
install -d -m 755 /etc/systemd/logind.conf.d

# --------------------------------------------------------------------------
# 5. Permissoes e ajustes finais
# --------------------------------------------------------------------------
log "Ajustando permissoes e chaves..."
# Chaves do pacman (o ISO nao precisa da chave privada de build)
pacman-key --init >/dev/null 2>&1 || true
pacman-key --populate archlinux cachyos >/dev/null 2>&1 || true

# --------------------------------------------------------------------------
# 6. Modulos customizados do Calamares
# --------------------------------------------------------------------------
# Os .conf padrao (welcome, users, partition...) tambem sao shipped pelo
# pacote cachyos-calamares; deixa-los no airootfs causaria conflito de
# arquivos no pacstrap. Eles ficam em staging e sao aplicados aqui, depois
# da instalacao dos pacotes, sobrescrevendo os arquivos do pacote.
log "Aplicando modulos customizados do Calamares..."
if [ -d /root/walos-calamares-modules ]; then
    install -d -m 755 /etc/calamares/modules
    cp -a /root/walos-calamares-modules/. /etc/calamares/modules/
    rm -rf /root/walos-calamares-modules
fi

# NVIDIA: garante o modeset tambem via modprobe
install -d -m 755 /etc/modprobe.d

# --------------------------------------------------------------------------
# 7. Tema de icones padrao "Breeze Chameleon Light" (pastas mudam com
#    a cor do esquema do Plasma; logo do menu continua a do WalOS via
#    heranca do WalOS-Breeze — nenhum start-here proprio).
#    WalOS-Breeze (Breeze puro) e Plasma6-Blue continuam disponiveis
#    como alternativas no seletor de temas.
# --------------------------------------------------------------------------
log "Ajustando temas de icones (padrao: Breeze Chameleon Light)..."
if [ -f "/usr/share/icons/Breeze Chameleon Light/index.theme" ]; then
    # Herda do WalOS-Breeze para a logo do menu continuar sendo a do WalOS
    sed -i 's/^Inherits=.*/Inherits=WalOS-Breeze,hicolor/' "/usr/share/icons/Breeze Chameleon Light/index.theme"
    rm -f "/usr/share/icons/Breeze Chameleon Light"/places/*/start-here* \
          "/usr/share/icons/Breeze Chameleon Light"/apps/*/start-here* \
          "/usr/share/icons/Breeze Chameleon Light"/places/symbolic/start-here*
    if command -v gtk-update-icon-cache >/dev/null 2>&1; then
        gtk-update-icon-cache -f -t "/usr/share/icons/Breeze Chameleon Light" >/dev/null 2>&1 || true
    fi
fi
if [ -f /usr/share/icons/WalOS-Breeze/index.theme ]; then
    if command -v gtk-update-icon-cache >/dev/null 2>&1; then
        gtk-update-icon-cache -f -t /usr/share/icons/WalOS-Breeze >/dev/null 2>&1 || true
    fi
fi
if [ -f /usr/share/icons/Plasma6-Blue/index.theme ]; then
    # Herda do WalOS-Breeze para o botao do menu continuar com a logo WalOS
    sed -i 's/^Inherits=.*/Inherits=WalOS-Breeze,breeze,hicolor/' /usr/share/icons/Plasma6-Blue/index.theme
    # Sem start-here proprio: a logo vem do WalOS-Breeze herdado
    rm -f /usr/share/icons/Plasma6-Blue/scalable/places/start-here.svg \
          /usr/share/icons/Plasma6-Blue/scalable/apps/start-here.svg \
          /usr/share/icons/Plasma6-Blue/scalable/places/start-here-kickoff.svg
    if command -v gtk-update-icon-cache >/dev/null 2>&1; then
        gtk-update-icon-cache -f -t /usr/share/icons/Plasma6-Blue >/dev/null 2>&1 || true
    fi
fi
rm -rf /root/icon-themes

# --------------------------------------------------------------------------
# 7b. Repositorio local [walos] (piloto: walos-icons, sem assinatura por
#     enquanto). So registra a secao se o banco veio no airootfs
#     (copiado pelo build.sh a partir de repo/).
# --------------------------------------------------------------------------
if [ -f /usr/share/walos/repo/walos.db.tar.gz ]; then
    log "Registrando repositorio [walos] (online assinado, arquivo local de reserva)..."
    if [ -f /usr/share/walos/repo-key.asc ]; then
        pacman-key --add /usr/share/walos/repo-key.asc >/dev/null 2>&1 || true
        WALOS_FPR="$(gpg --show-keys --with-colons /usr/share/walos/repo-key.asc 2>/dev/null | awk -F: '/^fpr/{print $10; exit}')"
        [ -n "$WALOS_FPR" ] && pacman-key --lsign-key "$WALOS_FPR" >/dev/null 2>&1 || true
    fi
    cat >> /etc/pacman.conf <<'EOF'

# WalOS (online assinado; arquivo local embutido na ISO como reserva)
[walos]
Server = https://wellingtonfreiman2.github.io/walos/
Server = file:///usr/share/walos/repo
SigLevel = Required
EOF
fi

# --------------------------------------------------------------------------
# 8. Flatpak (loja de apps): remoto Flathub do sistema + catalogo AppStream
# --------------------------------------------------------------------------
log "Configurando Flatpak (Flathub)..."
if command -v flatpak >/dev/null 2>&1; then
    flatpak remote-add --if-not-exists --system flathub \
        https://dl.flathub.org/repo/flathub.flatpakrepo >/dev/null 2>&1 || true
    flatpak update --appstream >/dev/null 2>&1 || true
fi

# --------------------------------------------------------------------------
# 8b. Compatibilidade Calamares x kpmcore (skew de repos rolling):
# o cachyos-calamares linka libkpmcore.so.13 (modulo de particao),
# mas o kpmcore do Arch ja bumpou para .so.14 (26.11+). Simplesmente
# linkar .13 -> .so.14 FAZ o Calamares dar segfault ao enumerar
# discos reais (ABI mudou) — testado no hardware. Correto: pinar o
# kpmcore 26.08.3-1 (ultimo com a .so.13, deps KF6 compativeis) do
# arquivo do Arch. Remover o pin quando o cachyos-calamares for
# reconstruido contra a .so.14 (conferir o NEEDED do modulo de
# particao com readelf). Fallback: symlink (abre, mas pode crashar).
# --------------------------------------------------------------------------
log "Pinando kpmcore compativel com o Calamares (26.08.3, .so.13)..."
# Pacote versionado no repo (airootfs/root) e libs extraidas com tar:
# o chroot do mkarchiso nao tem rede confiavel (curl falha) e o
# pacman -U aborta no check de espaco ("could not determine root
# mount point") — extrair as libs do pacote e trocar no lugar.
# O db do pacman continua marcando 26.12.0-1; um pacman -Syu futuro
# repomoe 26.12, o que e ok fora do live (Calamares so roda nele).
KPMCORE_PKG="kpmcore-26.08.3-1-x86_64.pkg.tar.zst"
KPM_TMP="$(mktemp -d)"
if [ -f "/root/$KPMCORE_PKG" ] \
   && tar -I zstd -xf "/root/$KPMCORE_PKG" -C "$KPM_TMP" >/dev/null 2>&1 \
   && [ -e "$KPM_TMP/usr/lib/libkpmcore.so.13" ]; then
    # Pacote inteiro por cima (libs + helper kpmcore_externalcommand
    # + plugins de backend): copiar so as libs deixa helper/plugins
    # da .so.14 orfaos e o backend nao inicializa ("Failed to
    # initialize KPMcore backend", abort).
    cp -a "$KPM_TMP"/usr/. /usr/
    rm -f /usr/lib/libkpmcore.so.14 /usr/lib/libkpmcore.so.26.12.0
    log "kpmcore pinado OK (libkpmcore.so.13 real)."
else
    log "AVISO: nao consegui pinar o kpmcore; usando symlink .so.13 -> .so.14 (fallback)."
    [ -e /usr/lib/libkpmcore.so.14 ] && ln -sf libkpmcore.so.14 /usr/lib/libkpmcore.so.13 || true
fi
rm -rf "$KPM_TMP" "/root/$KPMCORE_PKG"

# --------------------------------------------------------------------------
# 9. Plymouth (tela de boot)
# --------------------------------------------------------------------------
# Tema padrao "walos" em two-step (engine C padrao do Plymouth,
# mesma do "spinner": fundo solido + watermark, sem interpretador
# script nem PNG 1920x1080 em tela cheia no initramfs). O antigo
# tema script travava no fim do boot — a barra parava e o desktop
# nao abria (handover Plymouth -> SDDM/Plasma).
# O live NAO usa Plymouth no initramfs (padrao CachyOS Live: sem
# hook plymouth em archiso.conf — travava no hardware NVIDIA);
# o tema abaixo vale para o sistema instalado, que herda este
# plymouthd.conf via unpackfs. walos-finalize redefine o mesmo
# tema no alvo e roda mkinitcpio -P (com hook plymouth + NVIDIA).
log "Configurando tema de boot Plymouth do instalado (walos two-step)..."
if command -v plymouth-set-default-theme >/dev/null 2>&1; then
    plymouth-set-default-theme walos || true
fi
mkinitcpio -p linux >/dev/null 2>&1 || true

# Limpa cache de pacotes do build para reduzir o ISO
rm -rf /var/cache/pacman/pkg/*

log "customize_airootfs.sh concluido."
