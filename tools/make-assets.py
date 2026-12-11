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

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "src"
AIROOTFS = ROOT / "iso" / "airootfs"

LOGO_SRC = SRC / "logo.png"          # logo para o menu do KDE
WALL_SRC = SRC / "wallpaper.jpg"     # papel de parede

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


def icon_theme(logo: Image.Image) -> None:
    theme = AIROOTFS / "usr/share/icons/WalOS-Breeze"
    dirs: list[str] = []

    # places/: icones do menu/logo do sistema
    for size in SIZES:
        d = f"places/{size}"
        dirs.append(d)
        out = theme / d
        for name in ("start-here-kde", "start-here", "distributor-logo", "walos-logo"):
            write_png(square(logo, size), out / f"{name}.png")

    # apps/: logo utilizavel por .desktop
    for size in SIZES:
        d = f"apps/{size}"
        dirs.append(d)
        write_png(square(logo, size), theme / d / "walos-logo.png")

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
            square(logo, size),
            AIROOTFS / f"usr/share/icons/hicolor/{size}x{size}/apps/walos-logo.png",
        )
    write_png(square(logo, 256), AIROOTFS / "usr/share/pixmaps/walos-logo.png")


def wallpapers(wall: Image.Image) -> None:
    pkg = AIROOTFS / "usr/share/wallpapers/WalOS"
    images = pkg / "contents/images"
    images.mkdir(parents=True, exist_ok=True)

    orig = wall.convert("RGB")
    W, H = orig.size

    # mantem o original e cria um 1920x1080 (upscale suave) para telas grandes
    orig.save(images / f"{W}x{H}.jpg", "JPEG", quality=95, optimize=True)
    if (W, H) != (1920, 1080):
        orig.resize((1920, 1080), Image.LANCZOS).save(
            images / "1920x1080.jpg", "JPEG", quality=93, optimize=True
        )
    if (W, H) != (2560, 1440):
        orig.resize((2560, 1440), Image.LANCZOS).save(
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


def installer_icon(logo: Image.Image) -> None:
    write_png(square(logo, 128), AIROOTFS / "usr/share/pixmaps/walos-installer.png")
    write_png(square(logo, 128), AIROOTFS / "usr/share/pixmaps/walos-gaming.png")


def main() -> None:
    for p in (LOGO_SRC, WALL_SRC):
        if not p.exists():
            raise SystemExit(f"asset ausente: {p}")

    logo = load_rgb(LOGO_SRC)
    wall = load_rgb(WALL_SRC)

    icon_theme(logo)
    wallpapers(wall)
    lookandfeel(wall)
    calamares_branding(logo, wall)
    sddm_theme(logo, wall)
    installer_icon(logo)

    # logo no /usr/share/walos (usado por splash/relatorios)
    write_png(square(logo, 512), AIROOTFS / "usr/share/walos/logo.png")

    print("Assets gerados com sucesso.")


if __name__ == "__main__":
    main()
