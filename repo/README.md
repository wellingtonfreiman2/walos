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
  `customize_airootfs.sh` registra a seção `[walos]`
  (`Server = file:///usr/share/walos/repo`, `SigLevel = Never`
  **somente neste piloto**) no `pacman.conf` do sistema.
- Os temas continuam embutidos no airootfs como antes (o ISO segue
  bootando igual); o repositório local serve para provar o canal:
  no sistema instalado, `sudo pacman -S walos-icons` deve funcionar
  offline a partir de `/usr/share/walos/repo`.

## Uso

```bash
cd ~/walos
./repo/build-repo.sh          # gera pacote + banco do repo
CLEAN=1 ./build-docker.sh     # ISO já com o [walos] embutido
```

## Próximos passos (fora do piloto)

- Assinar o repositório (chave GPG do WalOS, `SigLevel = Required`
  com a chave pública no ISO) e remover o `SigLevel = Never`
- Mover os temas do airootfs para o pacote e instalar via
  `packages.x86_64` a partir do `[walos]` no build (adeus duplicação)
- Publicar o repo num servidor (`Server = https://...`) para updates
  pós-instalação, e adicionar os próximos pacotes WalOS ao canal
