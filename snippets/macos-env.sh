#!/usr/bin/env bash
# Trecho seguro para carregar em ~/.zshenv ou ~/.zshrc (Zsh/Bash)

# 1. Padrao XDG para manter ~/.config limpo como no Linux
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-${HOME}/.config}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-${HOME}/.cache}"

# 2. Impede que o bsdtar do macOS inclua arquivos AppleDouble (._*) em tarballs
export COPYFILE_DISABLE=1

# 3. Ferramentas GNU (opcional: descomente apenas se scripts legados exigirem)
# Recomendado usar os binarios com prefixo 'g' (gsed, gtar, gdate) em vez de
# sobrescrever /usr/bin no PATH global.
# export PATH="/opt/homebrew/opt/coreutils/libexec/gnubin:${PATH}"
# export PATH="/opt/homebrew/opt/gnu-sed/libexec/gnubin:${PATH}"

# 4. Atalhos de portabilidade Linux -> macOS
alias xclip='pbcopy'
alias xsel='pbpaste'
alias xdg-open='open'
