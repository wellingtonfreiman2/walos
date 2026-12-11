#!/usr/bin/env python3
"""WalOS - valida nomes de pacotes contra os repositorios Arch/CachyOS.

Baixa (uma vez) os bancos de dados de pacotes e confere as listas:
    iso/packages.x86_64
    iso/airootfs/usr/local/share/walos/pkglist-target.txt

Uso:
    python3 tools/check-packages.py [--db-dir DIR]

Observacao: e necessario internet na primeira execucao.
"""

from __future__ import annotations

import argparse
import os
import pickle
import sys
import tarfile
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_DB_DIR = Path(os.environ.get("WALOS_DB_DIR", "/tmp/opencode/db"))

DATABASES = {
    "os-core": "https://geo.mirror.pkgbuild.com/core/os/x86_64/core.db",
    "os-extra": "https://geo.mirror.pkgbuild.com/extra/os/x86_64/extra.db",
    "os-multilib": "https://geo.mirror.pkgbuild.com/multilib/os/x86_64/multilib.db",
    "cachy-cachyos": "https://mirror.cachyos.org/repo/x86_64/cachyos/cachyos.db",
    "c-cachyos-v3": "https://mirror.cachyos.org/repo/x86_64_v3/cachyos-v3/cachyos-v3.db",
    "c-cachyos-core-v3": "https://mirror.cachyos.org/repo/x86_64_v3/cachyos-core-v3/cachyos-core-v3.db",
    "c-cachyos-extra-v3": "https://mirror.cachyos.org/repo/x86_64_v3/cachyos-extra-v3/cachyos-extra-v3.db",
}

PACKAGE_FILES = [
    ROOT / "iso" / "packages.x86_64",
    ROOT / "iso" / "airootfs" / "usr" / "local" / "share" / "walos" / "pkglist-target.txt",
]


def download(url: str, dest: Path) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    tmp = dest.with_suffix(dest.suffix + ".part")
    print(f"  baixando {url}")
    with urllib.request.urlopen(url, timeout=120) as resp, open(tmp, "wb") as fh:
        while chunk := resp.read(1 << 20):
            fh.write(chunk)
    tmp.replace(dest)


def parse_db(path: Path) -> set[str]:
    names: set[str] = set()
    with tarfile.open(path, "r:*") as tar:
        for member in tar.getmembers():
            if not member.isfile() or not member.name.endswith("/desc"):
                continue
            data = tar.extractfile(member)
            if data is None:
                continue
            text = data.read().decode("utf-8", "replace")
            if "%NAME%\n" in text:
                names.add(text.split("%NAME%\n", 1)[1].split("\n", 1)[0].strip())
    return names


def build_index(db_dir: Path) -> dict[str, set[str]]:
    cache = db_dir / "idx.pkl"
    if cache.exists():
        with open(cache, "rb") as fh:
            idx = pickle.load(fh)
        if idx:
            print(f"  usando indice em cache: {cache} ({len(idx)} pacotes)")
            return idx

    idx: dict[str, set[str]] = {}
    for repo, url in DATABASES.items():
        db = db_dir / f"{repo}.db"
        if not db.exists():
            try:
                download(url, db)
            except Exception as exc:  # noqa: BLE001
                print(f"  aviso: nao foi possivel baixar {repo}: {exc}", file=sys.stderr)
                continue
        try:
            names = parse_db(db)
        except Exception as exc:  # noqa: BLE001
            print(f"  aviso: banco invalido {db}: {exc}", file=sys.stderr)
            continue
        for name in names:
            idx.setdefault(name, set()).add(repo)

    if idx:
        db_dir.mkdir(parents=True, exist_ok=True)
        with open(cache, "wb") as fh:
            pickle.dump(idx, fh)
    return idx


def read_packages(path: Path) -> list[str]:
    packages: list[str] = []
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        packages.append(line.split()[0])
    return packages


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--db-dir", type=Path, default=DEFAULT_DB_DIR)
    args = parser.parse_args()

    print("WalOS - verificacao de pacotes")
    idx = build_index(args.db_dir)
    if not idx:
        print("erro: nenhum banco de pacotes disponivel (sem internet?)", file=sys.stderr)
        return 2

    failed = False
    for path in PACKAGE_FILES:
        if not path.exists():
            print(f"aviso: {path} nao existe")
            continue
        packages = read_packages(path)
        missing = [p for p in packages if p not in idx]
        print(f"\n{path.relative_to(ROOT)}: {len(packages)} pacotes")
        if missing:
            failed = True
            print("  NAO ENCONTRADOS:")
            for pkg in missing:
                print(f"    - {pkg}")
        else:
            print("  todos os pacotes existem nos repositorios.")

    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
