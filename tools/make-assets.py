#!/usr/bin/env python3
"""
WalOS - gera todos os assets graficos (icones, wallpapers, temas SDDM/Calamares)
a partir dos arquivos originais em assets/src/.

Requer Pillow (python-pillow). Rode a partir da raiz do projeto:

    python3 tools/make-assets.py

Os PNGs gerados sao versionados no repositorio, portanto o build do ISO NAO
precisa de Pillow.
"""
from __future__ import annotations

import json
import shutil
from pathlib import Path

from PIL import Image, ImageChops, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "src"
AIROOTFS = ROOT / "iso" / "airootfs"

LOGO_SRC = SRC / "logo.png"          # logo principal (branding/SDDM/Calamares)
MENU_SRC = SRC / "logo-menu.png"     # logo do menu do KDE (fundo branco)
ABOUT_SRC = SRC / "logo-about.jpg"   # logo grande do Sobre o sistema (fundo branco)
WALL_SRC = SRC / "wallpaper.jpg"     # papel de parede (desktop/SDDM/LnF)
GRUB_SRC = SRC / "grub-background.jpg"  # fundo dedicado do menu de boot (GRUB/Syslinux)
STORE_ICON_SRC = SRC / "store-icon.png"  # icone do app WalOS Store (sacola azul)

SIZES = [16, 22, 24, 32, 48, 64, 128, 256, 512]


def load_rgb(path: Path) -> Image.Image:
    img = Image.open(path)
    if img.mode not in ("RGB", "RGBA"):
        img = img.convert("RGBA")
    return img


def square(img: Image.Image, size: int) -> Image.Image:
    """Redimensiona mantendo o quadrado (a arte original e 1:1)."""
    return img.resize((size, size), Image.LANCZOS)


def write_png(img: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, "PNG", optimize=True)


def _white_to_alpha(img: Image.Image) -> Image.Image:
    """Fundo (quase) branco vira transparencia; o resto fica opaco."""
    darkest = ImageChops.darker(ImageChops.darker(img.getchannel("R"), img.getchannel("G")), img.getchannel("B"))
    alpha = darkest.point(lambda v: 0 if v > 242 else min(255, (255 - v) * 2))
    rgba = img.convert("RGBA")
    rgba.putalpha(alpha)
    return rgba


def _crop_pad_square(rgba: Image.Image, size: int, pad: float = 0.06) -> Image.Image:
    bbox = rgba.getchannel("A").getbbox()
    if bbox:
        rgba = rgba.crop(bbox)
    side = int(max(rgba.size) * (1 + 2 * pad)) + 1
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.paste(rgba, ((side - rgba.size[0]) // 2, (side - rgba.size[1]) // 2), rgba)
    return canvas.resize((size, size), Image.LANCZOS)


def about_logo() -> None:
    # Logo exibida em Configuracoes > Sobre o sistema (kcm-about-distrorc LogoPath)
    rgba = _white_to_alpha(Image.open(ABOUT_SRC).convert("RGB"))
    write_png(_crop_pad_square(rgba, 512), AIROOTFS / "usr/share/walos/about-logo.png")

def menu_master(path: Path) -> Image.Image:
    """Logo do menu: fundo branco vira transparencia, recorta no conteudo
    (a arte antiga ocupava so ~55% do canvas e ficava pequena no menu)
    e centraliza com respiro em um canvas quadrado 1024x1024."""
    rgba = _white_to_alpha(Image.open(path).convert("RGB"))
    return _crop_pad_square(rgba, 1024, pad=0.08)


def white_on_alpha(img: Image.Image) -> Image.Image:
    """Mesma arte, mas toda branca (para fundos escuros, ex.: splash)."""
    out = Image.new("RGBA", img.size, (255, 255, 255, 0))
    out.putalpha(img.convert("RGBA").getchannel("A"))
    return out


def icon_theme(logo: Image.Image, menu: Image.Image) -> None:
    theme = AIROOTFS / "usr/share/icons/WalOS-Breeze"
    dirs: list[str] = []

    # places/: icones do menu/logo do sistema (logo nova, recortada)
    for size in SIZES:
        d = f"places/{size}"
        dirs.append(d)
        out = theme / d
        for name in ("start-here-kde", "start-here", "distributor-logo", "walos-logo"):
            write_png(square(menu, size), out / f"{name}.png")

    # apps/: logo utilizavel por .desktop (botao do menu Kickoff)
    for size in SIZES:
        d = f"apps/{size}"
        dirs.append(d)
        write_png(square(menu, size), theme / d / "walos-logo.png")

    lines = [
        "[Icon Theme]",
        "Name=WalOS-Breeze",
        "Comment=Breeze com a identidade visual do WalOS",
        "Inherits=breeze,breeze-dark,hicolor",
        "Directories=" + ",".join(dirs),
        "",
    ]
    for d in dirs:
        ctx = "Places" if d.startswith("places/") else "Applications"
        size = d.split("/")[1]
        lines += [f"[{d}]", f"Size={size}", f"Context={ctx}", "Type=Fixed", ""]
    (theme / "index.theme").write_text("\n".join(lines), encoding="utf-8")

    # hicolor: garante que o nome "walos-logo" funcione em qualquer tema
    for size in (32, 48, 64, 128, 256, 512):
        write_png(
            square(menu, size),
            AIROOTFS / f"usr/share/icons/hicolor/{size}x{size}/apps/walos-logo.png",
        )
    write_png(square(menu, 256), AIROOTFS / "usr/share/pixmaps/walos-logo.png")


def wallpapers(wall: Image.Image) -> None:
    pkg = AIROOTFS / "usr/share/wallpapers/WalOS"
    images = pkg / "contents/images"
    images.mkdir(parents=True, exist_ok=True)

    orig = wall.convert("RGB")
    W, H = orig.size

    def sharp(img: Image.Image, percent: int = 55) -> Image.Image:
        # O original e 1344x756: o upscale para 1920/2560 sem nitidez
        # ficava estourado/desfocado nas telas de boot e no desktop.
        return img.filter(ImageFilter.UnsharpMask(radius=2, percent=percent, threshold=2))

    # mantem o original e cria um 1920x1080 (upscale suave) para telas grandes
    orig.save(images / f"{W}x{H}.jpg", "JPEG", quality=95, optimize=True)
    if (W, H) != (1920, 1080):
        sharp(orig.resize((1920, 1080), Image.LANCZOS), 50).save(
            images / "1920x1080.jpg", "JPEG", quality=93, optimize=True
        )
    if (W, H) != (2560, 1440):
        sharp(orig.resize((2560, 1440), Image.LANCZOS), 60).save(
            images / "2560x1440.jpg", "JPEG", quality=92, optimize=True
        )

    # preview usado pelo sistema de configuracoes
    orig.resize((1024, int(1024 * H / W)), Image.LANCZOS).save(
        pkg / "contents/screenshot.png", "PNG", optimize=True
    )

    meta = {
        "KPackageStructure": "Wallpaper/Images",
        "KPlugin": {
            "Authors": [{"Name": "WalOS"}],
            "Id": "WalOS",
            "License": "CC-BY-SA-4.0",
            "Name": "WalOS",
            "Description": "Papel de parede oficial do WalOS",
        },
    }
    (pkg / "metadata.json").write_text(
        json.dumps(meta, indent=4, ensure_ascii=False) + "\n", encoding="utf-8"
    )


def lookandfeel(wall: Image.Image) -> None:
    lnf = AIROOTFS / "usr/share/plasma/look-and-feel/org.walos.desktop"
    prev = lnf / "contents/previews"
    prev.mkdir(parents=True, exist_ok=True)
    wall.convert("RGB").resize((1024, 576), Image.LANCZOS).save(
        prev / "preview.png", "PNG", optimize=True
    )
    wall.convert("RGB").resize((1920, 1080), Image.LANCZOS).save(
        lnf / "contents/previews/fullscreenpreview.jpg", "JPEG", quality=90
    )


def calamares_branding(logo: Image.Image, wall: Image.Image) -> None:
    brand = AIROOTFS / "etc/calamares/branding/walos"
    brand.mkdir(parents=True, exist_ok=True)
    write_png(square(logo, 256), brand / "logo.png")
    write_png(square(logo, 128), brand / "icon.png")
    wall.convert("RGB").resize((1280, 720), Image.LANCZOS).save(
        brand / "welcome.png", "PNG", optimize=True
    )
    # imagem lateral (sidebar) no tom do wallpaper
    sidebar = wall.convert("RGB").crop((0, 0, 400, 756)).resize((400, 900), Image.LANCZOS)
    sidebar.save(brand / "sidebar.png", "PNG", optimize=True)


def sddm_theme(logo: Image.Image, wall: Image.Image) -> None:
    theme = AIROOTFS / "usr/share/sddm/themes/walos"
    theme.mkdir(parents=True, exist_ok=True)
    write_png(square(logo, 256), theme / "logo.png")
    wall.convert("RGB").resize((1920, 1080), Image.LANCZOS).save(
        theme / "background.jpg", "JPEG", quality=90, optimize=True
    )


def plymouth_theme(menu: Image.Image) -> None:
    # Tela de boot (Plymouth): tema two-step padrao (mesma engine C
    # do "spinner"), fundo solido escuro + watermark WalOS. NAO usar
    # o antigo tema "script" com PNG 1920x1080 em tela cheia no
    # initramfs: travava a barra no fim do boot e nao entregava ao
    # desktop. Os frames animation-*/throbber-* e os PNGs de dialogo
    # (entry/lock/bullet/capslock/keyboard) vem do tema spinner do
    # pacote plymouth e sao versionados como estao; aqui so geramos
    # o watermark.png (logo branca do WalOS).
    theme = AIROOTFS / "usr/share/plymouth/themes/walos"
    theme.mkdir(parents=True, exist_ok=True)
    canvas = Image.new("RGBA", (256, 128), (0, 0, 0, 0))
    logo = white_on_alpha(menu).resize((112, 112), Image.LANCZOS)
    canvas.alpha_composite(logo, ((256 - 112) // 2, (128 - 112) // 2))
    write_png(canvas, theme / "watermark.png")


def splash_screen(menu: Image.Image) -> None:
    # Splash do Plasma (tela "Bem-Vindo" apos o login): logo branca sobre
    # fundo escuro definido no Splash.qml.
    out = (
        AIROOTFS
        / "usr/share/plasma/look-and-feel/org.walos.desktop/contents/splash/images"
    )
    write_png(square(white_on_alpha(menu), 512), out / "logo.png")


def boot_menu_assets(menu: Image.Image, grub_wall: Image.Image) -> None:
    """Menus de boot com arte WalOS (fundo dedicado grub-background.jpg):
    - BIOS (Syslinux): iso/syslinux/splash.png (640x480, fundo
      escurecido + logo branca no topo; o mkarchiso copia esse nome exato)
    - UEFI (GRUB) e GRUB do sistema instalado: themes/walos com
      background.png (fundo do boot) + logo.png (branca) p/ o theme.txt.
      As fontes dejavu_*.pf2 do tema sao versionadas como estao (nao
      sao geradas aqui): ver theme.txt e /etc/grub.d/99-walos-fonts.
    """
    branco = white_on_alpha(menu)

    # --- Syslinux (BIOS): vesamenu usa modo 640x480 ---
    W, H = 640, 480
    orig = grub_wall.convert("RGB")
    cw = int(orig.size[1] * W / H)  # corte central 4:3
    x0 = (orig.size[0] - cw) // 2
    bg = orig.crop((x0, 0, x0 + cw, orig.size[1])).resize((W, H), Image.LANCZOS)
    bg = bg.filter(ImageFilter.UnsharpMask(radius=2, percent=55, threshold=2))
    bg = ImageEnhance.Brightness(bg).enhance(0.5).convert("RGBA")
    logo = branco.resize((144, 144), Image.LANCZOS)
    bg.alpha_composite(logo, ((W - 144) // 2, 28))
    splash = ROOT / "iso" / "syslinux" / "splash.png"
    splash.parent.mkdir(parents=True, exist_ok=True)
    bg.convert("RGB").save(splash, "PNG", optimize=True)

    # --- GRUB (UEFI da ISO + sistema instalado) ---
    # Fundo escurecido para o menu/logo terem contraste; logo em 256px
    # (tamanho nativo que o componente image do GRUB exibe).
    fundo = grub_wall.convert("RGB").resize((1920, 1080), Image.LANCZOS)
    fundo = fundo.filter(ImageFilter.UnsharpMask(radius=2, percent=60, threshold=2))
    fundo = ImageEnhance.Brightness(fundo).enhance(0.55)
    logo_grub = branco.resize((256, 256), Image.LANCZOS)
    for base in (
        ROOT / "iso" / "grub" / "themes" / "walos",
        AIROOTFS / "usr/share/grub/themes/walos",
    ):
        base.mkdir(parents=True, exist_ok=True)
        fundo.save(base / "background.png", "PNG", optimize=True)
        write_png(logo_grub, base / "logo.png")
        _sel_tiles(base)


def _sel_tiles(base: Path) -> None:
    """Pixmaps do item selecionado do boot_menu do GRUB (estilo box 9-slice).

    Tiles PEQUENOS (4px): a caixa selecionada mede
    item_height + tile_n + tile_s e o passo entre itens mede
    item_height + item_spacing - tile. Com tiles de 16px a caixa
    (item_height+32) cobria o texto do item seguinte (bug do seletor
    invadindo as opcoes, reproduzido em QEMU). Com 4px: caixa =
    44+8 = 52px e passo = 44+20-4 = 60px (ver theme.txt).
    """
    from PIL import ImageDraw

    box = Image.new("RGBA", (480, 56), (0, 0, 0, 0))
    ImageDraw.Draw(box).rounded_rectangle([0, 0, 479, 55], radius=3, fill=(24, 78, 140, 235))
    t = 4
    tiles = {
        "sel_nw.png": box.crop((0, 0, t, t)),
        "sel_n.png": box.crop((100, 0, 100 + t, t)),
        "sel_ne.png": box.crop((480 - t, 0, 480, t)),
        "sel_w.png": box.crop((0, 26, t, 26 + t)),
        "sel_c.png": box.crop((232, 26, 232 + t, 26 + t)),
        "sel_e.png": box.crop((480 - t, 26, 480, 26 + t)),
        "sel_sw.png": box.crop((0, 56 - t, t, 56)),
        "sel_s.png": box.crop((100, 56 - t, 100 + t, 56)),
        "sel_se.png": box.crop((480 - t, 56 - t, 480, 56)),
    }
    for name, tile in tiles.items():
        tile.save(base / name, "PNG", optimize=True)


def store_assets(menu: Image.Image) -> None:
    # WalOS Store: logo escura (sidebar clara) e branca (hero do app)
    base = AIROOTFS / "usr/share/walos-store"
    base.mkdir(parents=True, exist_ok=True)
    write_png(square(menu, 512), base / "logo.png")
    write_png(square(white_on_alpha(menu), 512), base / "logo-white.png")


def store_icon() -> None:
    """Icone do WalOS Store: recorta a sacola azul do fundo cinza da
    arte (store-icon.png), aplica mascara de cantos arredondados e
    gera os tamanhos do tema hicolor (o .desktop usa Icon=walos-store;
    painel/menu/janela pegam dai)."""
    from PIL import ImageDraw

    src = Image.open(STORE_ICON_SRC).convert("RGB")
    w, h = src.size
    px = src.load()
    minx, miny, maxx, maxy = w, h, 0, 0
    for y in range(0, h, 3):
        for x in range(0, w, 3):
            r, g, b = px[x, y]
            if b > r + 18 and b > g + 6 and b > 60:
                minx, miny = min(minx, x), min(miny, y)
                maxx, maxy = max(maxx, x), max(maxy, y)
    if maxx <= minx or maxy <= miny:
        raise SystemExit("store-icon.png: sacola azul nao encontrada")
    side = int(max(maxx - minx, maxy - miny) * 1.04) + 1
    cx, cy = (minx + maxx) // 2, (miny + maxy) // 2
    x0, y0 = max(0, cx - side // 2), max(0, cy - side // 2)
    crop = Image.new("RGB", (side, side), (192, 192, 192))
    crop.paste(src.crop((x0, y0, x0 + side, y0 + side)), (0, 0))
    icon = crop.resize((512, 512), Image.LANCZOS).convert("RGBA")
    mask = Image.new("L", (512, 512), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, 511, 511], radius=96, fill=255)
    icon.putalpha(mask)
    for size in (512, 256, 128, 64, 48, 32):
        out = AIROOTFS / f"usr/share/icons/hicolor/{size}x{size}/apps"
        out.mkdir(parents=True, exist_ok=True)
        write_png(icon.resize((size, size), Image.LANCZOS), out / "walos-store.png")
    write_png(icon.resize((256, 256), Image.LANCZOS),
              AIROOTFS / "usr/share/pixmaps/walos-store.png")


def installer_icon(logo: Image.Image) -> None:
    write_png(square(logo, 128), AIROOTFS / "usr/share/pixmaps/walos-installer.png")
    write_png(square(logo, 128), AIROOTFS / "usr/share/pixmaps/walos-gaming.png")


def main() -> None:
    for p in (LOGO_SRC, MENU_SRC, ABOUT_SRC, WALL_SRC, GRUB_SRC):
        if not p.exists():
            raise SystemExit(f"asset ausente: {p}")

    logo = load_rgb(LOGO_SRC)
    menu = menu_master(MENU_SRC)
    wall = load_rgb(WALL_SRC)
    grub_wall = load_rgb(GRUB_SRC)

    icon_theme(logo, menu)
    wallpapers(wall)
    lookandfeel(wall)
    calamares_branding(logo, wall)
    sddm_theme(logo, wall)
    plymouth_theme(menu)
    splash_screen(menu)
    about_logo()
    boot_menu_assets(menu, grub_wall)
    store_assets(menu)
    store_icon()
    installer_icon(logo)

    # logo no /usr/share/walos (usado por splash/relatorios)
    write_png(square(logo, 512), AIROOTFS / "usr/share/walos/logo.png")

    print("Assets gerados com sucesso.")


if __name__ == "__main__":
    main()
