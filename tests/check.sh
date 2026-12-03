#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT_DIR}"

PDF_OUT="${ROOT_DIR}/dist/linux-para-macos.pdf"
MAX_BYTES=10485760 # 10 MB

echo "==> [1/5] Validando scripts shell (shellcheck + shfmt)..."
SHELL_FILES=(snippets/*.sh tests/*.sh)
shellcheck "${SHELL_FILES[@]}"
shfmt -d -i 2 -ci "${SHELL_FILES[@]}"

if [[ "$(uname -s)" == "Darwin" ]]; then
  echo "==> [1b/5] Smoke test dry-run dos scripts macOS..."
  ./snippets/bootstrap.sh --dry-run >/dev/null
  ./snippets/create-case-sensitive-volume.sh --dry-run >/dev/null
  echo "OK: Dry-run de bootstrap.sh e create-case-sensitive-volume.sh."
fi

echo "==> [2/5] Validando arquivos .plist e .toml..."
for plist in snippets/*.plist; do
  if command -v plutil >/dev/null 2>&1; then
    plutil -lint "${plist}"
  elif command -v xmllint >/dev/null 2>&1; then
    xmllint --noout "${plist}"
  else
    echo "Erro: nem plutil nem xmllint disponivel para validar ${plist}." >&2
    exit 1
  fi
done

for tomlfile in snippets/*.toml; do
  python3 -c 'import sys, tomllib, pathlib; tomllib.loads(pathlib.Path(sys.argv[1]).read_text())' "${tomlfile}"
  echo "OK: ${tomlfile} (TOML)"
done

echo "==> [3/5] Validando arquivos .nix..."
if command -v nix-instantiate >/dev/null 2>&1; then
  for nixfile in snippets/*.nix; do
    nix-instantiate --parse "${nixfile}" >/dev/null
    echo "OK: ${nixfile} (parse)"
  done
  if command -v nixfmt >/dev/null 2>&1; then
    nixfmt --check snippets/*.nix
  fi
  if command -v statix >/dev/null 2>&1; then
    statix check snippets/
  fi
else
  echo "AVISO: 'nix-instantiate' nao encontrado localmente; validacao .nix ignorada (obrigatoria no CI)."
fi

echo "==> [4/5] Compilando PDF com Typst..."
mkdir -p "${ROOT_DIR}/dist"
typst compile --root "${ROOT_DIR}" "${ROOT_DIR}/main.typ" "${PDF_OUT}"

if [[ ! -f "${PDF_OUT}" ]]; then
  echo "Erro: PDF nao foi gerado em ${PDF_OUT}." >&2
  exit 1
fi

echo "==> [5/5] Verificando tamanho, metadados, fontes embutidas e copy-paste..."
PDF_SIZE="$(wc -c <"${PDF_OUT}" | tr -d '[:space:]')"
if ((PDF_SIZE > MAX_BYTES)); then
  echo "Erro: PDF excede 10 MB (${PDF_SIZE} bytes)." >&2
  exit 1
fi
echo "OK: Tamanho do PDF = ${PDF_SIZE} bytes (< ${MAX_BYTES} bytes)."

PDF_INFO="$(pdfinfo "${PDF_OUT}")"
echo "${PDF_INFO}" | grep -q "Title:.*Linux para macOS"
PAGES="$(echo "${PDF_INFO}" | awk '/^Pages:/ {print $2}')"
if [[ -z "${PAGES}" ]] || ((PAGES < 1)); then
  echo "Erro: Contagem de paginas invalida (${PAGES:-vazio})." >&2
  exit 1
fi
echo "OK: Metadados e contagem de paginas (${PAGES} paginas)."

if ! pdffonts "${PDF_OUT}" | awk 'NR>2 && $(NF-4) != "yes" {print "Fonte nao embutida:", $0; bad=1} END {exit bad}'; then
  exit 1
fi
echo "OK: Todas as fontes estao embutidas (subsetting)."

PDF_TEXT="$(pdftotext "${PDF_OUT}" -)"
# shellcheck disable=SC2016
EXPECTED_STRINGS=(
  'eval "$(/opt/homebrew/bin/brew shellenv)"'
  'StartCalendarInterval'
  'darwin-rebuild switch --flake'
  'COPYFILE_DISABLE=1'
  "sed -i '' 's/foo/bar/g' config.txt"
  'codesign -s - --force'
  'otool -L'
  'diskutil apfs addVolume'
  'launchctl bootstrap'
  'plutil -lint'
  'sudo_local'
  'fs_usage'
  'scutil --dns'
  'ifconfig lo0 alias'
  'hidutil'
  'docker buildx build'
  'powermetrics'
  'memory_pressure'
  'no Capítulo 6'
  'A Cheat Sheet de Bolso'
  'B Script de Bootstrap'
  'C Playbook de Troubleshooting'
)

for expected in "${EXPECTED_STRINGS[@]}"; do
  if ! grep -Fq -- "${expected}" <<<"${PDF_TEXT}"; then
    echo "Erro: String esperada nao encontrada na extracao de texto do PDF: ${expected}" >&2
    exit 1
  fi
done

if grep -Fq -- 'no Seção 6' <<<"${PDF_TEXT}"; then
  echo "Erro: Referencia cruzada incorreta 'no Seção 6' encontrada no PDF." >&2
  exit 1
fi

echo "OK: Fidelidade de copy-paste, sumario e referencias cruzadas verificados."
echo "==> Todas as verificacoes concluidas com sucesso!"
