# WalOS

Distribuição Linux baseada em **Arch Linux** com kernel e pacotes de desempenho do
**CachyOS**, KDE Plasma minimalista, tema Breeze claro com a identidade visual do
WalOS, suporte a **Secure Boot com senha MOK pedida durante a instalação** e uma
**Central de Jogos** para instalar Steam, Lutris, MangoHud, Goverlay e tudo o que
é preciso para o máximo desempenho em jogos.

> Este é um projeto de perfil `archiso` + instalador Calamares. O ISO **não pode
> ser gerado nesta máquina** (Linux Mint, sem root e sem Arch/container). Use um
> host Arch/CachyOS ou o `build-docker.sh`.

---

## Recursos

- **Base Arch rolling** com os repositórios oficiais.
- **Kernel `linux-cachyos`** (BORE/sched-ext e patches de desempenho) no sistema
  instalado, com headers para DKMS.
- **NVIDIA**: `nvidia-open` na mídia live (pré-compilado) e `nvidia-open-dkms` no
  sistema instalado, já que a RTX 50 (Blackwell) exige o módulo aberto.
- **KDE Plasma 6 minimalista** com os aplicativos pedidos:
  Dolphin, Konsole (abre com fastfetch), Kate, Gwenview, Ark, VLC,
  Spectacle (captura de tela) e codecs GStreamer/FFmpeg completos.
- **Discover removido** (`plasma-discover`/`discover` em `IgnorePkg`).
- **Tema WalOS**:
  - Look-and-Feel `org.walos.desktop` (base Breeze claro)
  - tema de ícones `WalOS-Breeze`
  - wallpaper `WalOS` (KPackage de imagens, 3 resoluções)
  - logo do menu Kickoff e tema de login SDDM
- **Secure Boot via shim + MOK**:
  - chaves geradas **por instalação** (nenhuma chave privada vai no ISO);
  - GRUB e kernels assinados automaticamente;
  - senha MOK pedida durante a instalação;
  - hook do pacman reassina kernel/GRUB após atualizações.
- **Tela de boot (Plymouth)** no tema **WalOS two-step** (engine C padrão do Plymouth, mesma do “spinner”: fundo sólido escuro, spinner e watermark WalOS — o antigo tema script com PNG em tela cheia travava a barra no fim do boot e não entregava ao desktop) e **splash padrão do KDE (Breeze)** ao logar (o splash customizado “Bem-Vindo” travava a barra pós-login; segue disponível em Configurações). **Menus de boot com logo e fundo dedicado** (Syslinux na BIOS e GRUB na UEFI, mesmo tema no GRUB do sistema instalado), com fontes DejaVu do próprio tema e seletor dimensionado para não invadir os itens.
- **Tema de ícones Breeze Chameleon Light** (padrão): ícones baseados no Breeze cujas **pastas mudam de cor com o esquema de cores do Plasma** (o “camaleão”), com os símbolos nas pastas; **sem `start-here` próprio** — herdando do `WalOS-Breeze` para o botão do menu continuar com a **logo do WalOS**. `WalOS-Breeze` (Breeze puro) e `Plasma6-Blue` continuam no ISO como alternativas no seletor de temas (ambos também herdando a logo); painel inferior **não flutuante e opaco**. A WalOS Store resolve cada ícone pelo tema atual/`hicolor` e pelo ícone real do Flatpak (cache AppStream/exports, montado uma vez na carga — sem travar a interface), com reserva pela categoria do AppStream, em vez de ícone genérico de pasta; na abertura, a loja baixa para cache (`~/.cache/walos-store/icons`) os ícones reais dos apps do catálogo curado a partir do Flathub, para que programas ainda não instalados (LibreWolf, Falkon, Spotify...) apareçam com o ícone próprio. **AppImage**: seção **AppImages** própria na WalOS Store, para instalar (botão “Instalar AppImage...”, copia para `~/Applications` e registra no menu) e remover (botão Remover de cada item), ou pelo helper `walos-appimage-install`; o suporte FUSE vem do pacote `fuse2`. Ícone da Loja (`walos-store`, sacola azul de `assets/src/store-icon.png`) no painel — que a fixa no lugar do Discover —, menu e janela.
- **Central de Jogos** (`walos-gaming-setup`): Steam, Lutris, GameMode,
  MangoHud, Goverlay, Wine CachyOS, Vulkan, gamescope, Heroic, Faugus,
  ProtonUp-Qt, `scx-scheds`, ananicy, zram e monitoramento. O **GameMode
  (64 e 32 bits)** e o **Firefox** já vêm instalados por padrão.
- **WalOS Update**: aplicativo para atualizar o sistema pelos repositórios (Arch + CachyOS/v3) com confirmação em diálogo; o hook `walos-sign` reassina kernel/GRUB para o Secure Boot após as atualizações.
- **Ajustes de desempenho**: `cachyos-settings`, `ananicy-cpp`,
  `cachyos-ananicy-rules`, `scx-scheds`, `zram-generator`, `irqbalance`,
  `power-profiles-daemon`, `vm.max_map_count` alto para jogos.
- Repositórios **x86-64-v3** habilitados automaticamente quando a CPU suporta.

---

## Requisitos

### Para gerar o ISO

- Arch Linux, CachyOS ou container `archlinux` com `--privileged`;
- root;
- internet;
- ~20 GB livres em disco;
- `archiso`, `squashfs-tools`, `libisoburn`, `mtools`, `dosfstools`,
  `e2fsprogs` (o `build.sh` instala).

### Para instalar

- PC x86-64 com UEFI (recomendado) ou BIOS;
- 4 GB de RAM no live (8 GB recomendado);
- 30 GB de disco (Btrfs, ext4 ou XFS);
- internet durante a instalação (o kernel CachyOS, o driver NVIDIA e os pacotes
  de desempenho são baixados do repositório CachyOS);
- pendrive de 8 GB ou maior.

> **Secure Boot**: a mídia live **não é assinada**. Para dar boot no pendrive é
> preciso desligar o Secure Boot no firmware. A instalação reativa o Secure Boot
> (shim + MOK) e, no primeiro boot, o **MokManager** pede a senha MOK definida
> durante a instalação. Depois disso o sistema inicia com Secure Boot ligado.

---

## Estrutura do projeto

```
walos/
├── build.sh                     # build em Arch/CachyOS
├── build-docker.sh              # build em container Arch
├── verify.sh                    # verificações estáticas
├── assets/
│   ├── src/logo.png             # logo original
│   └── src/wallpaper.jpg        # wallpaper original
├── tools/
│   ├── make-assets.py           # gera ícones/wallpapers/branding
│   └── check-packages.py        # valida nomes de pacotes
└── iso/                         # perfil archiso
    ├── profiledef.sh
    ├── packages.x86_64
    ├── pacman.conf              # config usada só no build
    ├── syslinux/                # boot BIOS
    ├── efiboot/                 # boot UEFI (systemd-boot)
    └── airootfs/
        ├── etc/                 # configurações do live e do alvo
        │   ├── calamares/       # instalador
        │   ├── sddm.conf.d/
        │   ├── xdg/kdeglobals
        │   └── ...
        ├── root/customize_airootfs.sh
        └── usr/
            ├── local/bin/       # scripts WalOS
            ├── local/share/walos/
            ├── share/plasma/look-and-feel/org.walos.desktop/
            ├── share/wallpapers/WalOS/
            ├── share/icons/Breeze Chameleon Light/ (padrão; tema upstream L4ki, sem start-here próprio)
            ├── share/icons/Plasma6-Blue/   (alternativa; tools/build-plasma6-blue-icons.py)
            ├── share/icons/WalOS-Breeze/
            └── share/sddm/themes/walos/
```

---

## Gerar o ISO (Arch/CachyOS)

```bash
git clone <este-projeto> walos   # ou copie a pasta
cd walos
sudo ./build.sh
```

O script:

1. instala `archiso` e ferramentas de build;
2. instala `cachyos-keyring`/`cachyos-mirrorlist` no host, se necessário
   (faz backup de `/etc/pacman.conf`);
3. roda `mkarchiso` e deixa o ISO em `out/`.

Opções úteis:

```bash
sudo CLEAN=1 ./build.sh          # apaga work/ antes de começar
sudo REGEN_ASSETS=1 ./build.sh   # regenera ícones/wallpapers (precisa Pillow)
WORK_DIR=/dados/work OUT_DIR=/dados/out sudo -E ./build.sh
```

### Gerar em container (qualquer distro com Docker)

```bash
./build-docker.sh
# ou
DOCKER=podman ./build-docker.sh
```

O container usa `--privileged` porque o `mkarchiso` precisa de loop devices.
O resultado fica em `out/` (os arquivos podem pertencer ao root; use
`sudo chown -R $USER:$USER out work` se necessário).

---

## Gravar o pendrive

```bash
lsblk                                  # identifique o pendrive, ex.: /dev/sdX
sudo dd if=out/walos-*.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

Ou use o **Ventoy**, **balenaEtcher** ou **GNOME Disks**. O ISO é híbrido
(BIOS + UEFI).

---

## Instalação

1. Entre na UEFI e **desligue o Secure Boot** (a mídia live não é assinada).
2. Dê boot pelo pendrive e escolha **WalOS Live (instalador)**.
3. O SDDM faz autologin no usuário `walos` direto na área de trabalho,
   com a **janela de boas-vindas** do live (botões **Instalar o WalOS
   agora** e **Testar o Live CD**; o instalador em si **não** abre
   sozinho nem pede senha ao entrar). Para instalar, use o botão da
   janela ou clique no ícone **Instalar o WalOS** — a senha MOK é
   pedida nesse momento, antes de o Calamares abrir.
4. Escolha idioma (pt_BR), teclado ABNT2, disco e usuário.
5. Quando solicitado, **defina a senha MOK** (mínimo 6 caracteres). Ela será
   pedida uma única vez no próximo boot, na tela azul do MokManager.
6. Ao final, reinicie, **reative o Secure Boot** e conclua o enrolamento da
   chave do WalOS com a senha MOK.

> Se a tela ficar preta no live, escolha a entrada **modo de compatibilidade
> (`nomodeset`)** no menu de boot.
>
> Se o instalador não abrir, rode no terminal do live:
> `sudo calamares`.

### O que o instalador faz

- copia o sistema live (squashfs) para o disco;
- instala `linux-cachyos` + headers, remove o kernel genérico e o driver
  pré-compilado do live;
- instala o driver NVIDIA aberto (`nvidia-open-dkms`) quando detecta GPU NVIDIA;
- aplica os repositórios x86-64-v3 (se a CPU suportar);
- configura `mkinitcpio`, GRUB e identidade WalOS;
- gera chaves de Secure Boot, assina GRUB/kernels, instala o shim (assinado pela
  Microsoft) e registra o certificado no MokList com a senha informada;
- limpa usuário live, autologin, caches e configurações do instalador.

---

## Primeiro boot e uso

- O SDDM mostra o tema WalOS.
- No primeiro login, o script `walos-first-login` aplica o Look-and-Feel,
  o wallpaper e o tema de ícones (uma única vez por usuário) e **abre a
  WalOS Store em boas-vindas**. A loja também abre a cada login por
  padrão — o interruptor **“Iniciar com o sistema”** na barra lateral
  da loja desliga isso (grava `StartWithSystem=false` e remove o
  autostart; religar o botão reativa).
- O tema padrão é o Breeze claro (`BreezeLight`) com o logo do WalOS no menu.

### Central de Jogos

Abra **Central de Jogos do WalOS** no menu ou rode:

```bash
walos-gaming-setup          # menu interativo
walos-gaming-install-all    # instala o conjunto recomendado
```

O conjunto essencial instala:

- Steam, Lutris, GameMode (64 e 32 bits);
- MangoHud + Goverlay (e opção das versões `-git` mais recentes via AUR);
- gamescope, Vulkan, vkd3d, Wine CachyOS, winetricks, umu-launcher;
- Heroic, Faugus, ProtonUp-Qt (opcional);
- `nvtop`, `nvidia-settings` (NVIDIA) ou `lact` (AMD);
- `cachyos-settings`, `ananicy-cpp`, `scx-scheds`, zram, irqbalance.

Dicas exibidas pelo próprio programa:

```text
mangohud %command%              # overlay do MangoHud na Steam
gamemoderun %command%           # GameMode
gamemoderun mangohud %command%  # os dois
Shift+F12                       # alterna o overlay do MangoHud
```

O MangoHud é configurado em `~/.config/MangoHud/MangoHud.conf`.

### Secure Boot

- As chaves ficam em `/etc/walos/secureboot/` (`mok.key` com permissão 600).
- A senha usada fica em `/root/walos-mok-password.txt` (remova depois de
  concluir o enrolamento, se quiser).
- O hook `/etc/pacman.d/hooks/95-walos-sign.hook` chama `walos-sign` sempre que
  o kernel CachyOS ou o GRUB são atualizados.
- Para reassinar manualmente: `sudo walos-sign`.
- Para ver o estado: `mokutil --sb-state` e `bootctl status` (ou
  `efibootmgr -v`).

Se o MokManager não aparecer no primeiro boot, verifique se o Secure Boot está
ligado e se a entrada **WalOS** aponta para `\EFI\walos\shimx64.efi`:

```bash
efibootmgr -v
```

---

## Personalização

### Trocar logo e wallpaper

1. Substitua `assets/src/logo.png`, `assets/src/wallpaper.jpg` (desktop/SDDM) e/ou `assets/src/grub-background.jpg` (fundo do GRUB/Syslinux).
2. Rode:

```bash
python3 tools/make-assets.py
```

O script regenera:

- ícones `walos-logo` e `WalOS-Breeze` (16–512 px);
- wallpapers `1344x756`, `1920x1080` e `2560x1440`;
- branding do Calamares (`logo.png`, `icon.png`, `welcome.png`, `sidebar.png`);
- fundo/logo do tema SDDM.

### Cores e layout

- Cores/tema: `iso/airootfs/etc/xdg/kdeglobals` e
  `.../look-and-feel/org.walos.desktop/contents/defaults`.
- Painel e ícone do menu:
  `.../contents/layouts/org.kde.plasma.desktop-layout.js`.
- SDDM: `iso/airootfs/usr/share/sddm/themes/walos/`.
- Kernel e parâmetros: `iso/profiledef.sh` e
  `iso/airootfs/usr/local/share/walos/files/mkinitcpio.conf`.
- AppImage: helper `iso/airootfs/usr/local/bin/walos-appimage-install`
  (`install`/`remove`/`list`, sem root) + botão na WalOS Store; suporte
  FUSE pelo pacote `fuse2` em `iso/packages.x86_64`.
- Tema de ícones Plasma6-Blue (alternativa): edite
  `tools/build-plasma6-blue-icons.py` e rode
  `python3 tools/build-plasma6-blue-icons.py` (regenera
  `iso/airootfs/usr/share/icons/Plasma6-Blue/`; sem `start-here` próprio, a
  logo do menu vem do `WalOS-Breeze` herdado).

---

## Verificação

```bash
./verify.sh               # arquivos, bash -n, JSON/YAML, assets, coerência
./verify.sh --shellcheck  # + shellcheck (se instalado)
./verify.sh --packages    # + valida nomes de pacotes (baixa os bancos)
```

A validação de pacotes usa os bancos de `core`, `extra`, `multilib` e CachyOS.
Ela confirma que todos os nomes em `iso/packages.x86_64` e
`pkglist-target.txt` existem.

---

## Limitações e observações

- **O ISO não foi gerado/testado nesta máquina** (sem root, sem Arch e sem
  container). O perfil foi validado estaticamente; o build real precisa ser
  feito em Arch/CachyOS ou via Docker.
- A mídia live usa o kernel `linux` do Arch e o driver `nvidia-open`
  pré-compilado; o sistema instalado usa `linux-cachyos` + `nvidia-open-dkms`.
- É necessária internet durante a instalação para baixar o kernel CachyOS, o
  driver NVIDIA e os pacotes de desempenho.
- O Secure Boot do live é desligado; a instalação configura shim+MOK e o
  firmware volta a ficar protegido após o enrolamento da chave.
- O Calamares vem do repositório CachyOS (`cachyos-calamares`), pois o Arch
  oficial não empacota o instalador e o `shim` do Arch não é assinado pela
  Microsoft.
- O projeto não é afiliado à Arch Linux, KDE, CachyOS ou NVIDIA.

---

## Créditos

- [Arch Linux](https://archlinux.org) e [archiso](https://gitlab.archlinux.org/archlinux/archiso)
- [CachyOS](https://cachyos.org) (kernel, settings e Calamares)
- [KDE Plasma](https://kde.org/plasma-desktop)
- [Calamares](https://calamares.io)
- [shim-signed](https://github.com/rhboot/shim) e [MokManager](https://github.com/rhboot/shim)
