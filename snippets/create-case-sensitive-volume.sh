#!/usr/bin/env bash
set -euo pipefail

# Cria um volume APFS Case-Sensitive (APFSX) em ~/Developer sem reparticionar o disco.
# Uso: ./create-case-sensitive-volume.sh [--dry-run] [nome-do-volume]

DRY_RUN=false
if [[ "${1:-}" == "--dry-run" ]]; then
  DRY_RUN=true
  shift
fi

VOL_NAME="${1:-Developer}"
MOUNT_POINT="${HOME}/${VOL_NAME}"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Erro: este script deve ser executado apenas no macOS." >&2
  exit 1
fi

# Descobre o container APFS do volume raiz (/)
CONTAINER_ID="$(diskutil info / | awk -F': *' '/APFS Container:/ {print $2}')"
if [[ -z "${CONTAINER_ID}" ]]; then
  echo "Erro: nao foi possivel identificar o container APFS raiz." >&2
  exit 1
fi

echo "Container APFS detectado: ${CONTAINER_ID}"
echo "Volume alvo: ${VOL_NAME} (formato APFSX / Case-Sensitive)"
echo "Ponto de montagem desejado: ${MOUNT_POINT}"

if diskutil info "/Volumes/${VOL_NAME}" >/dev/null 2>&1; then
  echo "Aviso: o volume '${VOL_NAME}' ja existe. Nenhuma alteracao realizada."
  exit 0
fi

if [[ "${DRY_RUN}" == "true" ]]; then
  echo "[dry-run] Executaria: sudo diskutil apfs addVolume ${CONTAINER_ID} APFSX ${VOL_NAME} -mountpoint ${MOUNT_POINT}"
  exit 0
fi

mkdir -p "${MOUNT_POINT}"
sudo diskutil apfs addVolume "${CONTAINER_ID}" APFSX "${VOL_NAME}" -mountpoint "${MOUNT_POINT}"
sudo chown "${USER}:staff" "${MOUNT_POINT}"

echo "Volume '${VOL_NAME}' criado e montado em ${MOUNT_POINT}."
echo "Para persistir a montagem no boot, adicione o UUID via 'sudo vifs' (noauto/nobrowse conforme necessidade)."
