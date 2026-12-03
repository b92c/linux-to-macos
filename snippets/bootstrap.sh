#!/usr/bin/env bash
set -euo pipefail

# Bootstrap idempotente para estacoes macOS Apple Silicon (macOS 15+ Sequoia)
# Flags:
#   --dry-run          Simula as acoes sem alterar o sistema
#   --skip-defaults    Pula configuracoes de sistema via 'defaults write'
#   --brewfile <path>  Caminho alternativo para o Brewfile

DRY_RUN=false
SKIP_DEFAULTS=false
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BREWFILE_PATH="${SCRIPT_DIR}/Brewfile"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    --skip-defaults)
      SKIP_DEFAULTS=true
      shift
      ;;
    --brewfile)
      BREWFILE_PATH="${2:-}"
      if [[ -z "${BREWFILE_PATH}" ]]; then
        echo "Erro: --brewfile exige um caminho." >&2
        exit 1
      fi
      shift 2
      ;;
    *)
      echo "Uso: $0 [--dry-run] [--skip-defaults] [--brewfile <caminho>]" >&2
      exit 1
      ;;
  esac
done

run_cmd() {
  if [[ "${DRY_RUN}" == "true" ]]; then
    echo "[dry-run] $*"
  else
    "$@"
  fi
}

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Erro: este script deve ser executado apenas no macOS." >&2
  exit 1
fi

if [[ "$(uname -m)" != "arm64" ]]; then
  echo "Aviso: arquitetura $(uname -m) detectada (esperado arm64 / Apple Silicon)." >&2
fi

# 1. Xcode Command Line Tools
if ! xcode-select -p >/dev/null 2>&1; then
  echo "Instalando Xcode Command Line Tools..."
  run_cmd xcode-select --install || true
  echo "Conclua a instalacao pela janela do sistema e execute este script novamente."
  exit 0
fi

# 2. Rosetta 2 (opcional para containers/binarios amd64)
if [[ "$(uname -m)" == "arm64" ]] && ! /usr/bin/pgrep -q oahd; then
  echo "Instalando Rosetta 2..."
  run_cmd softwareupdate --install-rosetta --agree-to-license || true
fi

# 3. Homebrew no prefixo padrao Apple Silicon (/opt/homebrew)
if [[ ! -x /opt/homebrew/bin/brew ]]; then
  echo "Instalando Homebrew..."
  if [[ "${DRY_RUN}" == "true" ]]; then
    echo "[dry-run] Instalaria Homebrew em /opt/homebrew"
  else
    NONINTERACTIVE=1 /bin/bash -c \
      "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  fi
fi

if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

ZPROFILE="${HOME}/.zprofile"
# shellcheck disable=SC2016
BREW_ENV_LINE='eval "$(/opt/homebrew/bin/brew shellenv)"'
if [[ ! -f "${ZPROFILE}" ]] || ! grep -Fq "${BREW_ENV_LINE}" "${ZPROFILE}"; then
  echo "Persistindo Homebrew no ${ZPROFILE}..."
  if [[ "${DRY_RUN}" == "true" ]]; then
    echo "[dry-run] Adicionaria '${BREW_ENV_LINE}' em ${ZPROFILE}"
  else
    printf '\n%s\n' "${BREW_ENV_LINE}" >>"${ZPROFILE}"
  fi
fi

# 4. Pacotes declarativos via Brewfile
if [[ -f "${BREWFILE_PATH}" ]]; then
  echo "Aplicando Brewfile (${BREWFILE_PATH})..."
  run_cmd brew bundle --file="${BREWFILE_PATH}"
fi

# 5. Diretorios XDG para compatibilidade com ferramentas Linux
echo "Garantindo diretorios XDG..."
run_cmd mkdir -p "${HOME}/.config" "${HOME}/.local/share" "${HOME}/.cache"

# 6. Touch ID persistente para sudo (/etc/pam.d/sudo_local)
if [[ ! -f /etc/pam.d/sudo_local ]]; then
  echo "Habilitando Touch ID persistente no sudo..."
  if [[ "${DRY_RUN}" == "true" ]]; then
    echo "[dry-run] Configuraria /etc/pam.d/sudo_local com pam_tid.so"
  elif [[ -f /etc/pam.d/sudo_local.template ]]; then
    sed 's/^#auth/auth/' /etc/pam.d/sudo_local.template | sudo tee /etc/pam.d/sudo_local >/dev/null
  else
    printf "auth       sufficient     pam_tid.so\n" | sudo tee /etc/pam.d/sudo_local >/dev/null
  fi
fi

# 7. Configuracao SSH com macOS Keychain
run_cmd mkdir -p "${HOME}/.ssh"
run_cmd chmod 700 "${HOME}/.ssh"
SSH_CFG="${HOME}/.ssh/config"
if [[ ! -f "${SSH_CFG}" ]] || ! grep -q "UseKeychain yes" "${SSH_CFG}"; then
  echo "Configurando SSH + Keychain em ${SSH_CFG}..."
  if [[ "${DRY_RUN}" == "true" ]]; then
    echo "[dry-run] Adicionaria bloco Host * com UseKeychain yes em ${SSH_CFG}"
  else
    cat <<'EOF' >>"${SSH_CFG}"

Host *
  AddKeysToAgent yes
  UseKeychain yes
  IdentityFile ~/.ssh/id_ed25519
EOF
    chmod 600 "${SSH_CFG}"
  fi
fi

# 8. Preferencias essenciais via defaults
if [[ "${SKIP_DEFAULTS}" == "false" ]]; then
  echo "Aplicando configuracoes essenciais de sistema (defaults)..."
  run_cmd defaults write -g ApplePressAndHoldEnabled -bool false
  run_cmd defaults write -g KeyRepeat -int 2
  run_cmd defaults write -g InitialKeyRepeat -int 15
  run_cmd defaults write com.apple.finder AppleShowAllExtensions -bool true
  run_cmd defaults write com.apple.finder ShowPathbar -bool true
  run_cmd defaults write com.apple.dock autohide -bool true
  run_cmd defaults write com.apple.dock show-recents -bool false
  run_cmd killall Finder || true
  run_cmd killall Dock || true
fi

echo "Bootstrap concluido com sucesso."
