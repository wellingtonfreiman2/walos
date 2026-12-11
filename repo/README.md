# Repositório `[walos]` (piloto)

Objetivo: validar o pipeline completo de distribuição de pacotes do
WalOS começando pelo pacote de **ícones** (`walos-icons`).

## Como funciona o piloto

- `PKGBUILD` empacota os temas que já vivem no perfil archiso
  (`iso/airootfs/usr/share/icons/`): **Breeze Chameleon Light**
  (padrão, upstream L4ki/Breeze-Chameleon-Icons), **WalOS-Breeze**
  (logo do menu) e **Plasma6-Blue** (alternativa).
- `build-repo.sh` roda o `makepkg` + `repo-add` num container Arch e
  gera `walos-icons-*.pkg.tar.zst`, `walos.db.tar.gz` e
  `walos.files.tar.gz` nesta pasta (não versionados).
- Na hora de gerar a ISO, o `build.sh` copia esses artefatos para
  `iso/airootfs/usr/share/walos/repo/` **se eles existirem**, e o
  `customize_airootfs.sh` registra a seção `[walos]` no
  `pacman.conf` do sistema **somente se o banco estiver lá**.
- Os temas continuam embutidos no airootfs como antes (o ISO segue
  bootando igual); o repositório serve para updates pós-instalação:
  no sistema instalado, `sudo pacman -Syu` busca o `[walos]` online
  (e cai para a cópia local embutida se estiver offline).

## Publicação online (GitHub Pages, assinado)

- Chave GPG do repositório: `WalOS Repository <repo@walos.local>`
  (ed25519, gerada localmente — **a chave privada fica só em
  `~/.gnupg` desta máquina; faça backup dela e do certificado de
  revogação**, sem backup não há como assinar updates futuros).
  A chave **pública** está no ISO em
  `/usr/share/walos/repo-key.asc` e é importada no keyring do pacman
  pelo `customize_airootfs.sh` (`SigLevel = Required`).
- Os artefatos assinados são publicados na branch **`gh-pages`**,
  servida em `https://wellingtonfreiman2.github.io/walos/`:
  `walos.db.tar.gz(.sig)`, `walos.files.tar.gz(.sig)` e
  `walos-icons-*.pkg.tar.zst(.sig)`.
- O `build-repo.sh` detecta a chave local (monta `~/.gnupg` no
  container) e roda `makepkg --sign` + `repo-add --sign`
  automaticamente; sem chave, gera sem assinatura (o repo online
  não aceita — precisa republicar).
- Para publicar uma versão nova: rode `./repo/build-repo.sh`, copie
  os artefatos de `repo/` para um worktree da branch `gh-pages`,
  commite e dê push em `gh-pages`.

## Uso

```bash
cd ~/walos
./repo/build-repo.sh          # gera pacote + banco do repo
CLEAN=1 ./build-docker.sh     # ISO já com o [walos] embutido
```

## Próximos passos

- Mover os temas do airootfs para o pacote e instalar via
  `packages.x86_64` a partir do `[walos]` no build (adeus duplicação)
- Adicionar os próximos pacotes WalOS ao canal (scripts, temas,
  wallpapers) e automatizar a publicação da `gh-pages` no build-repo
