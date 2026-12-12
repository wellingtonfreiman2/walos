#!/usr/bin/env bash
# shellcheck disable=SC2034
#
# Perfil archiso do WalOS.
# Base: Arch Linux rolling + kernel/repositorios CachyOS.

iso_name="walos"
iso_label="WALOS_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="WalOS <https://walos.local>"
iso_application="WalOS - midia live de instalacao"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="arch"

buildmodes=('iso')
bootmodes=('bios.syslinux'
           'uefi.grub')

arch="x86_64"
pacman_conf="pacman.conf"

airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '19' '-b' '1M')
bootstrap_tarball_compression=('zstd' '-c' '-T0' '--auto-threads=logical' '--long' '-19')

# Parametros de kernel usados nos menus de boot da midia live
kernel_params_x86_64="nowatchdog nvidia_drm.modeset=1 nvidia_drm.fbdev=1"

file_permissions=(
  ["/root"]="0:0:750"
  ["/usr/local/bin/walos-secureboot"]="0:0:755"
  ["/usr/local/bin/walos-sign"]="0:0:755"
  ["/usr/local/bin/walos-install-target"]="0:0:755"
  ["/usr/local/bin/walos-finalize"]="0:0:755"
  ["/usr/local/bin/walos-enable-cachy-repos"]="0:0:755"
  ["/usr/local/bin/walos-gaming-setup"]="0:0:755"
  ["/usr/local/bin/walos-gaming-install-all"]="0:0:755"
  ["/usr/local/bin/walos-first-login"]="0:0:755"
  ["/usr/local/bin/walos-installer-launcher"]="0:0:755"
  ["/usr/local/bin/walos-cleanup"]="0:0:755"
  ["/usr/local/bin/walos-about-info"]="0:0:755"
  ["/usr/local/bin/walos-update"]="0:0:755"
  ["/usr/local/bin/walos-store"]="0:0:755"
  ["/usr/local/bin/walos-store-helper"]="0:0:755"
  ["/root/customize_airootfs.sh"]="0:0:755"
  ["/etc/sudoers.d/10-walos-live"]="0:0:440"
  # mkarchiso normaliza o modo dos arquivos nao listados (644); estes
  # precisam de execucao (grub-mkconfig ignora script sem +x)
  ["/etc/grub.d/99-walos-fonts"]="0:0:755"
  ["/usr/local/bin/walos-appimage-install"]="0:0:755"
  ["/usr/local/bin/walos-welcome"]="0:0:755"
)
