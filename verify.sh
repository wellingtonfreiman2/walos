#!/usr/bin/env bash
#
# WalOS - verificacao estatica do perfil (roda em qualquer Linux)
#
# Uso:
#   ./verify.sh                 # tudo menos baixar bancos de pacotes
#   ./verify.sh --packages      # tambem valida nomes de pacotes (internet)
#   ./verify.sh --shellcheck    # roda shellcheck, se instalado
#
set -uo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR" || exit 1

DO_PACKAGES=0
DO_SHELLCHECK=0
for arg in "$@"; do
    case "$arg" in
        --packages) DO_PACKAGES=1 ;;
        --shellcheck) DO_SHELLCHECK=1 ;;
        -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
        *) echo "opcao desconhecida: $arg" >&2; exit 2 ;;
    esac
done

FAIL=0
pass() { printf '  \033[32mok\033[0m   %s\n' "$*"; }
fail() { printf '  \033[31mFALHA\033[0m %s\n' "$*"; FAIL=1; }
section() { printf '\n\033[1;34m== %s ==\033[0m\n' "$*"; }

# --------------------------------------------------------------------------
section "Arquivos obrigatorios"
# --------------------------------------------------------------------------
REQUIRED=(
    iso/profiledef.sh
    iso/packages.x86_64
    iso/pacman.conf
    iso/syslinux/syslinux.cfg
    iso/syslinux/archiso_head.cfg
    iso/syslinux/archiso_sys.cfg
    iso/syslinux/archiso_sys-linux.cfg
    iso/syslinux/archiso_tail.cfg
    iso/syslinux/splash.png
    iso/grub/grub.cfg
    iso/grub/fonts/unicode.pf2
    iso/grub/themes/walos/theme.txt
    iso/grub/themes/walos/background.png
    iso/grub/themes/walos/logo.png
    iso/grub/themes/walos/dejavu_14.pf2
    iso/airootfs/usr/share/grub/themes/walos/dejavu_bold_18.pf2
    iso/airootfs/etc/grub.d/99-walos-fonts
    assets/src/grub-background.jpg
    assets/src/wallpaper.jpg
    iso/airootfs/usr/share/grub/themes/walos/theme.txt
    iso/airootfs/usr/share/icons/Plasma6-Blue/index.theme
    iso/airootfs/usr/share/icons/Plasma6-Blue/scalable/places/folder-home.svg
    iso/airootfs/usr/share/icons/Plasma6-Blue/scalable/apps/org.kde.discover.svg
    iso/airootfs/usr/local/bin/walos-appimage-install
    "iso/airootfs/usr/share/icons/Breeze Chameleon Light/index.theme"
    "iso/airootfs/usr/share/icons/Breeze Chameleon Light/places/64/folder-download.svg"
    iso/airootfs/etc/os-release
    iso/airootfs/etc/pacman.conf
    iso/airootfs/etc/sddm.conf.d/10-walos.conf
    iso/airootfs/etc/calamares/settings.conf
    iso/airootfs/etc/calamares/branding/walos/branding.desc
    iso/airootfs/usr/local/bin/walos-install-target
    iso/airootfs/usr/local/bin/walos-finalize
    iso/airootfs/usr/local/bin/walos-secureboot
    iso/airootfs/usr/local/bin/walos-sign
    iso/airootfs/usr/local/bin/walos-cleanup
    iso/airootfs/usr/local/bin/walos-gaming-setup
    iso/airootfs/root/customize_airootfs.sh
    iso/airootfs/root/kpmcore-26.08.3-1-x86_64.pkg.tar.zst
    iso/airootfs/usr/share/plasma/look-and-feel/org.walos.desktop/metadata.json
    iso/airootfs/usr/share/plasma/look-and-feel/org.walos.desktop/contents/layouts/org.kde.plasma.desktop-layout.js
    iso/airootfs/usr/share/wallpapers/WalOS/metadata.json
    iso/airootfs/usr/share/sddm/themes/walos/Main.qml
    iso/airootfs/usr/share/sddm/themes/walos/theme.conf
    iso/airootfs/usr/share/plymouth/themes/walos/walos.plymouth
    iso/airootfs/usr/share/plymouth/themes/walos/watermark.png
    iso/airootfs/usr/share/plymouth/themes/walos/animation-0001.png
    iso/airootfs/usr/share/plasma/look-and-feel/org.walos.desktop/contents/splash/Splash.qml
    iso/airootfs/usr/share/plasma/look-and-feel/org.walos.desktop/contents/splash/images/logo.png
    assets/src/logo-menu.png
    assets/src/store-icon.png
    iso/airootfs/usr/share/icons/hicolor/512x512/apps/walos-store.png
    iso/airootfs/etc/skel/.bashrc
    iso/airootfs/etc/xdg/kcm-about-distrorc
    iso/airootfs/usr/local/bin/walos-about-info
    iso/airootfs/usr/share/walos/about-logo.png
    assets/src/logo-about.jpg
    iso/airootfs/usr/local/bin/walos-update
    iso/airootfs/usr/share/applications/walos-update.desktop
    iso/airootfs/usr/local/bin/walos-store
    iso/airootfs/usr/local/bin/walos-welcome
    iso/airootfs/etc/xdg/autostart/walos-welcome.desktop
    iso/airootfs/usr/local/bin/walos-store-helper
    iso/airootfs/usr/share/walos-store/qml/Main.qml
    iso/airootfs/usr/share/walos-store/logo.png
    iso/airootfs/usr/share/walos-store/logo-white.png
    iso/airootfs/usr/share/applications/walos-store.desktop
    iso/airootfs/usr/share/polkit-1/actions/org.walos.store.policy
)
for f in "${REQUIRED[@]}"; do
    [ -e "$f" ] && pass "$f" || fail "faltando: $f"
done

# Assets do menu/parede
for size in 16 22 24 32 48 64 128 256 512; do
    f="iso/airootfs/usr/share/icons/WalOS-Breeze/apps/$size/walos-logo.png"
    [ -s "$f" ] && pass "$f" || fail "faltando: $f"
done
for res in 1344x756 1920x1080 2560x1440; do
    f="iso/airootfs/usr/share/wallpapers/WalOS/contents/images/$res.jpg"
    [ -s "$f" ] && pass "$f" || fail "faltando: $f"
done

# --------------------------------------------------------------------------
section "Sintaxe Bash (bash -n)"
# --------------------------------------------------------------------------
while IFS= read -r -d '' script; do
    if head -n1 "$script" | grep -qE '(^#!/.*(bash|sh))|(^#!/usr/bin/env (bash|sh))'; then
        if bash -n "$script" 2>/tmp/walos-sh.err; then
            pass "${script#./}"
        else
            fail "${script#./}"
            sed 's/^/       /' /tmp/walos-sh.err
        fi
    fi
done < <(find . -path ./work -prune -o -path ./out -prune -o -type f -print0)

# --------------------------------------------------------------------------
section "JSON"
# --------------------------------------------------------------------------
while IFS= read -r -d '' json; do
    if python3 -m json.tool "$json" >/dev/null 2>&1; then
        pass "${json#./}"
    else
        fail "${json#./}"
    fi
done < <(find iso/airootfs -name '*.json' -print0)

# --------------------------------------------------------------------------
section "YAML"
# --------------------------------------------------------------------------
if python3 -c 'import yaml' >/dev/null 2>&1; then
    while IFS= read -r -d '' yml; do
        if python3 - "$yml" <<'PY'
import sys, yaml
with open(sys.argv[1], encoding="utf-8") as fh:
    list(yaml.safe_load_all(fh))
PY
        then
            pass "${yml#./}"
        else
            fail "${yml#./}"
        fi
    done < <(find iso/airootfs/etc/calamares -name '*.conf' -o -name 'branding.desc' | tr '\n' '\0')
else
    echo "  (PyYAML ausente - etapa ignorada)"
fi

# --------------------------------------------------------------------------
section "JavaScript do layout do Plasma"
# --------------------------------------------------------------------------
if command -v node >/dev/null 2>&1; then
    node --check iso/airootfs/usr/share/plasma/look-and-feel/org.walos.desktop/contents/layouts/org.kde.plasma.desktop-layout.js \
        && pass "layout.js" || fail "layout.js"
else
    echo "  (node ausente - etapa ignorada)"
fi

# --------------------------------------------------------------------------
section "Permissoes declaradas no profiledef.sh"
# --------------------------------------------------------------------------
while IFS= read -r path; do
    [ -z "$path" ] && continue
    if [ -e "iso/airootfs$path" ]; then
        pass "$path"
    else
        fail "permissoes para caminho inexistente: $path"
    fi
done < <(grep -oE '\["/[^"]+"\]' iso/profiledef.sh | sed 's/^\["//; s/"\]$//')

# --------------------------------------------------------------------------
section "Sanidade do conteudo"
# --------------------------------------------------------------------------
grep -q 'IgnorePkg.*plasma-discover' iso/airootfs/etc/pacman.conf \
    && pass "Discover bloqueado no pacman.conf" \
    || fail "Discover nao esta em IgnorePkg"

grep -q 'LookAndFeelPackage=org.walos.desktop' iso/airootfs/etc/xdg/kdeglobals \
    && pass "Look and Feel padrao definido" \
    || fail "Look and Feel padrao ausente em /etc/xdg/kdeglobals"

grep -q '"Id": "org.walos.desktop"' \
    iso/airootfs/usr/share/plasma/look-and-feel/org.walos.desktop/metadata.json \
    && pass "metadata.json do Look and Feel consistente" \
    || fail "Id do Look and Feel inconsistente"

grep -q '^Current=walos' iso/airootfs/etc/sddm.conf.d/10-walos.conf \
    && pass "tema SDDM WalOS ativo" \
    || fail "tema SDDM WalOS nao esta ativo"

if grep -Rqs 'p7zip' iso/packages.x86_64 iso/airootfs/usr/local/share/walos/pkglist-target.txt; then
    fail "p7zip foi renomeado para 7zip no Arch"
else
    pass "sem pacotes renomeados (p7zip)"
fi

if [ -x iso/airootfs/root/customize_airootfs.sh ] || [ -f iso/airootfs/root/customize_airootfs.sh ]; then
    pass "customize_airootfs.sh presente"
else
    fail "customize_airootfs.sh ausente"
fi

grep -q '^plymouth$' iso/packages.x86_64 \
    && pass "plymouth no packages.x86_64" \
    || fail "plymouth ausente em packages.x86_64"

! grep '^HOOKS=' iso/airootfs/etc/mkinitcpio.conf.d/archiso.conf | grep -q 'plymouth' \
    && pass "live sem hook plymouth no initramfs (padrao CachyOS Live)" \
    || fail "plymouth no initramfs do live (travava no hardware NVIDIA)"

grep -q 'plymouth' iso/airootfs/usr/local/share/walos/files/mkinitcpio.conf \
    && pass "hook plymouth no mkinitcpio do sistema instalado" \
    || fail "hook plymouth ausente no sistema instalado"

! grep '^kernel_params' iso/profiledef.sh | grep -q 'splash' \
    && grep -q 'nvidia_drm.fbdev=1' iso/profiledef.sh \
    && pass "live sem splash/quiet, com params NVIDIA modernos" \
    || fail "kernel_params do live com splash ou sem fbdev"

grep -q 'plymouth-set-default-theme walos' iso/airootfs/root/customize_airootfs.sh \
    && grep -q 'plymouth-set-default-theme walos' iso/airootfs/usr/local/bin/walos-finalize \
    && grep -q '^ModuleName=two-step' iso/airootfs/usr/share/plymouth/themes/walos/walos.plymouth \
    && pass "tema plymouth walos two-step padrao (instalado; live sem Plymouth)" \
    || fail "tema plymouth fora do two-step padrao (script travava o boot)"

grep -q 'Theme=org.kde.breeze.desktop' iso/airootfs/usr/share/plasma/look-and-feel/org.walos.desktop/contents/defaults \
    && grep -q 'Theme org.kde.breeze.desktop' iso/airootfs/usr/local/bin/walos-first-login \
    && pass "splash padrao KDE/Breeze (customizado travava pos-login)" \
    || fail "ksplash nao aponta para o splash padrao KDE/Breeze"

grep -q 'Bem-Vindo' iso/airootfs/usr/share/plasma/look-and-feel/org.walos.desktop/contents/splash/Splash.qml \
    && pass "Splash.qml com texto Bem-Vindo" \
    || fail "texto Bem-Vindo ausente do Splash.qml"

grep -q 'abm' iso/airootfs/usr/local/bin/walos-enable-cachy-repos \
    && pass "deteccao v3 aceita flag abm (AMD)" \
    || fail "deteccao v3 nao aceita abm (AMD ficaria sem v3)"

grep -q 'uefi.grub' iso/profiledef.sh \
    && pass "boot UEFI via GRUB (menu com logo/fundo)" \
    || fail "bootmode uefi.grub ausente no profiledef.sh"

grep -q 'MENU BACKGROUND splash.png' iso/syslinux/archiso_head.cfg \
    && pass "menu BIOS (syslinux) com fundo" \
    || fail "MENU BACKGROUND ausente no syslinux"

grep -q '^Theme=Breeze Chameleon Light$' iso/airootfs/usr/share/plasma/look-and-feel/org.walos.desktop/contents/defaults \
    && pass "tema de icones padrao Breeze Chameleon Light" \
    || fail "tema de icones padrao nao e Breeze Chameleon Light"

grep -q '^Inherits=WalOS-Breeze' "iso/airootfs/usr/share/icons/Breeze Chameleon Light/index.theme" \
    && pass "Chameleon herda WalOS-Breeze (logo do menu)" \
    || fail "Chameleon sem heranca do WalOS-Breeze (logo do menu)"

grep -q '^Inherits=breeze' iso/airootfs/usr/share/icons/WalOS-Breeze/index.theme \
    && pass "WalOS-Breeze herda breeze (icones fieis ao Breeze)" \
    || fail "WalOS-Breeze nao herda breeze"

[ -f iso/airootfs/usr/share/icons/WalOS-Breeze/places/48/start-here.png ] \
    && pass "logo do menu iniciar presente no WalOS-Breeze" \
    || fail "logo do menu iniciar ausente no WalOS-Breeze"

if find "iso/airootfs/usr/share/icons/Breeze Chameleon Light" -name 'start-here*' | grep -q .; then
    fail "start-here proprio no Chameleon (logo do menu seria trocada)"
else
    pass "Chameleon sem start-here proprio (logo do menu preservada)"
fi

[ ! -e iso/airootfs/usr/share/icons/WalOS-Breeze-Simbolos ] \
    && pass "tema Simbolos removido" \
    || fail "tema WalOS-Breeze-Simbolos ainda presente no ISO"

grep -qx 'fuse2' iso/packages.x86_64 \
    && pass "suporte a AppImage (fuse2) nos pacotes" \
    || fail "fuse2 ausente nos pacotes (AppImage sem FUSE)"

grep -q 'appimageApps' iso/airootfs/usr/local/bin/walos-store \
    && pass "loja com suporte a AppImage" \
    || fail "suporte a AppImage ausente na loja"

grep -q '_prefetch_store_icons' iso/airootfs/usr/local/bin/walos-store \
    && pass "loja baixa icones reais do catalogo (cache Flathub)" \
    || fail "prefetch de icones reais ausente na loja"

grep -qx 'firefox' iso/packages.x86_64 \
    && grep -qx 'firefox' iso/airootfs/usr/local/share/walos/pkglist-target.txt \
    && pass "Firefox instalado por padrao (live e alvo)" \
    || fail "Firefox ausente das listas de pacotes"

grep -qx 'gamemode' iso/packages.x86_64 \
    && grep -qx 'lib32-gamemode' iso/packages.x86_64 \
    && grep -qx 'gamemode' iso/airootfs/usr/local/share/walos/pkglist-target.txt \
    && pass "GameMode (64/32) instalado por padrao" \
    || fail "GameMode ausente das listas de pacotes"

[ -f iso/airootfs/etc/skel/.config/autostart/walos-store.desktop ] \
    && pass "loja com autostart padrao para usuarios novos" \
    || fail "autostart da loja ausente no skel"

! grep -q 'hide-menubar' iso/airootfs/usr/local/bin/walos-installer-launcher \
    && grep -q 'sudo env' iso/airootfs/usr/local/bin/walos-installer-launcher \
    && grep -q 'libkpmcore.so.13' iso/airootfs/root/customize_airootfs.sh \
    && pass "instalador abre direto via sudo env + compat kpmcore" \
    || fail "instalador: wrapper antigo ou sem compat kpmcore"

grep -q 'fastfetch' iso/airootfs/etc/skel/.bashrc \
    && grep -q 'slideshow:' iso/airootfs/etc/calamares/branding/walos/branding.desc \
    && grep -qx 'cachyos-settings' iso/packages.x86_64 \
    && grep -q 'pci-latency.service' iso/airootfs/usr/local/bin/walos-finalize \
    && pass "branding com slideshow; cachyos-settings no live + pci-latency" \
    || fail "branding sem slideshow ou live sem cachyos-settings"

grep -qx 'spectacle' iso/packages.x86_64 \
    && grep -qx 'gst-plugins-good' iso/packages.x86_64 \
    && grep -qx 'ffmpeg' iso/airootfs/usr/local/share/walos/pkglist-target.txt \
    && pass "terminal com fastfetch, Spectacle e codecs instalados" \
    || fail "fastfetch/Spectacle/codecs ausentes"

grep -q 'Icon=walos-store' iso/airootfs/usr/share/applications/walos-store.desktop \
    && [ -f iso/airootfs/usr/share/icons/hicolor/512x512/apps/walos-store.png ] \
    && pass "icone novo da Loja no .desktop e no tema hicolor" \
    || fail "icone da Loja nao aplicado"

grep -q 'text: "AppImages"' iso/airootfs/usr/share/walos-store/qml/Main.qml \
    && grep -q 'stack.currentIndex = 5' iso/airootfs/usr/share/walos-store/qml/Main.qml \
    && pass "Loja com secao AppImages propria (instalar/remover)" \
    || fail "secao AppImages ausente na Loja"

grep -q 'QLocalServer' iso/airootfs/usr/local/bin/walos-store \
    && ! grep -q 'nohup /usr/local/bin/walos-store' iso/airootfs/usr/local/bin/walos-first-login \
    && pass "Loja instancia unica e sem dupla abertura no login" \
    || fail "Loja ainda pode abrir duas vezes no login"

grep -q 'walos-store.desktop' iso/airootfs/usr/share/plasma/look-and-feel/org.walos.desktop/contents/layouts/org.kde.plasma.desktop-layout.js \
    && ! grep -q 'org.kde.discover' iso/airootfs/usr/share/plasma/look-and-feel/org.walos.desktop/contents/layouts/org.kde.plasma.desktop-layout.js \
    && pass "painel com Loja fixada no lugar do Discover" \
    || fail "painel sem a Loja fixada ou com Discover morto"

grep -q '/etc/walos/live-media' iso/airootfs/usr/local/bin/walos-welcome \
    && grep -q 'walos-welcome..="0:0:755"' iso/profiledef.sh \
    && grep -q 'walos-welcome.desktop' iso/airootfs/usr/local/bin/walos-finalize \
    && pass "janela de boas-vindas so no live (instalar agora/testar)" \
    || fail "janela de boas-vindas ausente ou sem guarda de live"

grep -q 'setAutostart' iso/airootfs/usr/local/bin/walos-store \
    && grep -q 'Iniciar com o sistema' iso/airootfs/usr/share/walos-store/qml/Main.qml \
    && pass "loja com botao de iniciar com o sistema" \
    || fail "botao de autostart ausente na loja"

grep -q 'gfxmode=1920x1080' iso/grub/grub.cfg \
    && grep -q 'GRUB_GFXMODE=1920x1080' iso/airootfs/usr/local/bin/walos-finalize \
    && pass "GRUB com gfxmode fixo (ISO e instalado, layout previsivel)" \
    || fail "GRUB sem gfxmode fixo na ISO ou no instalado"

grep -q 'item_height = 44' iso/grub/themes/walos/theme.txt \
    && grep -q 'item_spacing = 20' iso/grub/themes/walos/theme.txt \
    && grep -q 'DejaVu Sans Bold 18' iso/grub/themes/walos/theme.txt \
    && ! grep -q 'logo.png' iso/grub/themes/walos/theme.txt \
    && pass "GRUB: geometria do seletor, fontes DejaVu e sem logo duplicada" \
    || fail "theme.txt fora da geometria/fontes validadas no QEMU"

grep -q 'dejavu_bold_18.pf2' iso/grub/grub.cfg \
    && grep -q '99-walos-fonts..="0:0:755"' iso/profiledef.sh \
    && [ -x iso/airootfs/etc/grub.d/99-walos-fonts ] \
    && grep -q 'GRUB_FONT="/boot/grub/themes/walos/dejavu_18.pf2"' iso/airootfs/usr/local/bin/walos-finalize \
    && pass "GRUB: fontes pf2 carregadas na ISO e no instalado" \
    || fail "fontes DejaVu do GRUB nao carregadas (ISO ou instalado)"

grep -q 'module_blacklist=nvidia' iso/grub/grub.cfg \
    && grep -q 'module_blacklist=nvidia' iso/syslinux/archiso_sys-linux.cfg \
    && grep -q 'nvidia_drm.fbdev=1' iso/airootfs/usr/local/bin/walos-finalize \
    && pass "fallback live blacklist NVIDIA; instalado com fbdev=1" \
    || fail "fallback live/instalado sem os params NVIDIA do CachyOS"

[ -f assets/src/grub-background.jpg ] && [ -f assets/src/wallpaper.jpg ] \
    && pass "imagens fonte do desktop e do fundo do GRUB presentes" \
    || fail "wallpaper.jpg/grub-background.jpg ausente em assets/src"

[ ! -e iso/airootfs/usr/share/plymouth/themes/walos/walos.script ] \
    && [ ! -e iso/airootfs/usr/share/plymouth/themes/walos/background.png ] \
    && pass "Plymouth sem script/PNG de tela cheia (causa do travamento)" \
    || fail "tema Plymouth script antigo ainda presente"

grep -q 'UnsharpMask' tools/make-assets.py \
    && pass "fundos gerados com nitidez (UnsharpMask)" \
    || fail "make-assets sem nitidez nos fundos"

[ -f repo/PKGBUILD ] && [ -f repo/build-repo.sh ] \
    && pass "piloto do repositorio [walos] (PKGBUILD + build-repo.sh)" \
    || fail "piloto do repositorio [walos] ausente"

grep -q 'file:///usr/share/walos/repo' iso/airootfs/root/customize_airootfs.sh \
    && pass "customize registra [walos] condicional ao banco local" \
    || fail "registro do [walos] ausente no customize"

grep -q 'wellingtonfreiman2.github.io/walos' iso/airootfs/root/customize_airootfs.sh \
    && grep -q 'SigLevel = Required' iso/airootfs/root/customize_airootfs.sh \
    && pass "[walos] online assinado (https + SigLevel Required)" \
    || fail "[walos] online/assinado ausente no customize"

[ -f iso/airootfs/usr/share/walos/repo-key.asc ] \
    && pass "chave publica do repo [walos] no ISO" \
    || fail "chave publica do repo [walos] ausente"

grep -q 'repo/\*\.sig' build.sh \
    && pass "build copia as assinaturas do repo para o ISO" \
    || fail "build.sh nao copia os .sig do repo (fallback offline quebraria)"

grep -q 'panel.opacity = "opaque"' iso/airootfs/usr/share/plasma/look-and-feel/org.walos.desktop/contents/layouts/org.kde.plasma.desktop-layout.js \
    && pass "painel opaco e nao flutuante" \
    || fail "painel opaco/nao flutuante ausente no layout"

grep -q '^VERSION_ID="1.0"$' iso/airootfs/etc/os-release \
    && pass "os-release com VERSION_ID 1.0 (Sobre o sistema)" \
    || fail "VERSION_ID 1.0 ausente no os-release"

grep -q 'Wellington Freiman' iso/airootfs/usr/local/bin/walos-about-info \
    && pass "credito Desenvolvido por no Sobre o sistema" \
    || fail "credito do desenvolvedor ausente no walos-about-info"

grep -q 'LogoPath=/usr/share/walos/about-logo.png' iso/airootfs/etc/xdg/kcm-about-distrorc \
    && pass "logo personalizada no Sobre o sistema" \
    || fail "LogoPath ausente no kcm-about-distrorc"

grep -q '_loc_elem(comp, "description")' iso/airootfs/usr/local/bin/walos-store \
    && pass "loja prefere descricao pt_BR do AppStream" \
    || fail "loja nao localiza a descricao do AppStream"

grep -q 'pacman -Syu' iso/airootfs/usr/local/bin/walos-update \
    && pass "WalOS Update atualiza via pacman -Syu" \
    || fail "WalOS Update sem pacman -Syu"

grep -q 'repo_online' iso/airootfs/usr/local/bin/walos-update \
    && pass "WalOS Update distingue atualizado de sem conexao" \
    || fail "WalOS Update nao distingue atualizado de sem conexao"

if [ ! -e iso/airootfs/etc/xdg/autostart/walos-live-installer.desktop ]; then
    pass "instalador sem autostart no live (sem pedido de senha MOK ao entrar)"
else
    fail "autostart do instalador presente no live (MOK seria pedida ao entrar)"
fi

grep -q '^flatpak$' iso/packages.x86_64 \
    && pass "flatpak nos pacotes (WalOS Store)" \
    || fail "flatpak ausente em packages.x86_64"

grep -q 'walos-store-helper' iso/airootfs/usr/share/polkit-1/actions/org.walos.store.policy \
    && pass "acoes polkit da WalOS Store" \
    || fail "politica polkit da WalOS Store ausente"

# --------------------------------------------------------------------------
section "shellcheck"
# --------------------------------------------------------------------------
if [ "$DO_SHELLCHECK" = 1 ]; then
    if command -v shellcheck >/dev/null 2>&1; then
        while IFS= read -r -d '' script; do
            if head -n1 "$script" | grep -qE 'bash'; then
                if shellcheck -S warning "$script"; then
                    pass "${script#./}"
                else
                    fail "${script#./}"
                fi
            fi
        done < <(find iso/airootfs/usr/local/bin build.sh build-docker.sh -type f -print0)
    else
        echo "  (shellcheck ausente)"
    fi
else
    echo "  (use --shellcheck para rodar)"
fi

# --------------------------------------------------------------------------
section "Pacotes"
# --------------------------------------------------------------------------
if [ "$DO_PACKAGES" = 1 ]; then
    python3 tools/check-packages.py || FAIL=1
else
    echo "  (use --packages para validar nomes de pacotes)"
fi

# --------------------------------------------------------------------------
printf '\n'
if [ "$FAIL" -eq 0 ]; then
    printf '\033[1;32mVerificacao concluida sem erros.\033[0m\n'
else
    printf '\033[1;31mVerificacao encontrou problemas.\033[0m\n'
fi
exit "$FAIL"
