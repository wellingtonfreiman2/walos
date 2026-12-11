# Continuidade do projeto — backup antes de formatar e restauração depois

Guia rápido para formatar o PC (instalar o WalOS por cima do sistema
atual) sem perder o projeto nem a capacidade de assinar updates.

## Antes de formatar (backup)

1. **Chave GPG do repositório `[walos]`** — é a única coisa que NÃO
   existe em nenhum outro lugar. Sem ela, nenhum sistema já instalado
   aceita updates novos assinados por você.

   ```bash
   mkdir -p ~/backup-walos
   gpg --export-secret-keys repo@walos.local > ~/backup-walos/chave-privada.asc
   cp ~/.gnupg/openpgp-revocs.d/FCC4C71CD4D221D9F884DA2175F2422C7FDD7D76.rev ~/backup-walos/
   chmod 600 ~/backup-walos/chave-privada.asc
   ```

   Copie `~/backup-walos/` para um pendrive/HD externo (ou nuvem
   privada). Esse arquivo sem senha **é** a identidade do repo:
   nunca commite, publique ou envie para terceiros. Ideal: duas cópias.

2. **Arquivos pessoais**: Documentos, Imagens, Downloads, Músicas,
   senhas/bookmarks do navegador (sync ou exportar).

3. **(Opcional) VM do VirtualBox**: copie `~/VirtualBox VMs/` se
   quiser manter a máquina de teste como está (senão, recrie do zero
   com a ISO em ~10 min).

4. O resto é regenerável e não precisa de backup:
   - projeto `walos/` — está no GitHub (`wellingtonfreiman2/walos`)
   - ISO e `work/` — se refazem com `build-repo.sh` + `build-docker.sh`
   - repositório `[walos]` online já está publicado (branch `gh-pages`)

## Depois de formatar (instalando o WalOS)

1. Boot pela ISO do WalOS (Secure Boot **desligado** para o live),
   instalar pelo Calamares (disco, idioma, usuário, senha MOK).
2. Reiniciar, religar o Secure Boot e digitar a senha MOK no
   MokManager na primeira vez.
3. Restaurar a chave de assinatura:

   ```bash
   mkdir -p ~/.gnupg && chmod 700 ~/.gnupg
   gpg --import ~/backup-walos/chave-privada.asc   # do pendrive/HD externo
   gpg --list-secret-keys   # conferir: WalOS Repository <repo@walos.local>
   ```

4. Restaurar o ambiente de desenvolvimento:

   ```bash
   sudo pacman -S git gh docker
   gh auth login
   git clone https://github.com/wellingtonfreiman2/walos.git ~/walos
   sudo systemctl enable --now docker
   sudo usermod -aG docker $USER   # relogar depois para valer o grupo
   ```

5. Reconstruir artefatos e ISO (o `build-repo.sh` assina sozinho
   ao detectar a chave restaurada):

   ```bash
   cd ~/walos
   ./repo/build-repo.sh
   CLEAN=1 ./build-docker.sh
   ```

6. Sistemas já instalados **não precisam de nada**: a chave pública
   é a mesma, e o próximo `pacman -Syu` deles busca o `[walos]`
   online (`https://wellingtonfreiman2.github.io/walos/`).

## Comandos rápidos (copia e cola)

Depois de instalar o WalOS (pendrive do backup montado em `/media/wellington/<PENDRIVE>`):

```bash
# 1. Restaurar a chave de assinatura do [walos]
mkdir -p ~/.gnupg && chmod 700 ~/.gnupg
gpg --import /media/wellington/<PENDRIVE>/backup-walos/chave-privada.asc
gpg --list-secret-keys   # conferir: WalOS Repository <repo@walos.local>

# 2. Ferramentas + GitHub + projeto
sudo pacman -S git gh docker
gh auth login
git clone https://github.com/wellingtonfreiman2/walos.git ~/walos
cd ~/walos

# 3. Docker para os builds (relogar na sessao apos o usermod)
sudo systemctl enable --now docker
sudo usermod -aG docker $USER

# 4. Reconstruir artefatos do repo e a ISO
./repo/build-repo.sh
CLEAN=1 ./build-docker.sh
ls -lh out/
```

Rotina do dia a dia (editar → commitar → subir → gerar ISO de teste):

```bash
cd ~/walos
git add -A
git commit -m "mensagem da mudanca"
git push origin main
CLEAN=1 ./build-docker.sh    # ISO nova em ~/walos/out/
```

Publicar update no repositório `[walos]` online (depois de mudar um pacote):

```bash
cd ~/walos && ./repo/build-repo.sh
rm -rf /tmp/walos-pages && mkdir -p /tmp/walos-pages
git clone -b gh-pages https://github.com/wellingtonfreiman2/walos.git /tmp/walos-pages
cp ~/walos/repo/walos.db.tar.gz* ~/walos/repo/walos.files.tar.gz* ~/walos/repo/walos-icons-*.pkg.tar.zst* /tmp/walos-pages/
cd /tmp/walos-pages && git add -A && git commit -m "repo: update walos-icons" && git push origin gh-pages
cd ~/walos
```

## Se a chave privada for perdida

Não há recuperação: é preciso gerar uma chave nova, publicar a
pública e fazer os sistemas já instalados importá-la manualmente
(`pacman-key --add`) ou reinstalar uma ISO nova. Por isso o backup
do passo 1 — em dois lugares.
