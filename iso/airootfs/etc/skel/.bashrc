# WalOS - bashrc do usuario (base: padrao Arch)

[[ $- != *i* ]] && return

# fastfetch ao abrir o terminal (Konsole e shells interativos)
if command -v fastfetch >/dev/null 2>&1; then
    fastfetch
fi
