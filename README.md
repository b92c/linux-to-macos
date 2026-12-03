# Linux para macOS: Guia Definitivo de Engenharia, Arquitetura e Operações

**Versão atual:** `v1.0.0` · **Alvo:** `macOS 15+ (Sequoia) / Apple Silicon (ARM64)`

Repositório-fonte do guia técnico em PDF (**Typst**) voltado a desenvolvedores, DevOps, SREs e SysAdmins migrando de ambientes GNU/Linux para estações **macOS 15+ (Sequoia) em Apple Silicon (`arm64`)**.

Especificação completa do produto em [PRD.md](PRD.md) e histórico de entregas em [CHANGELOG.md](CHANGELOG.md).

## Pré-requisitos Locais (macOS)

```bash
brew install typst shellcheck shfmt poppler
```

## Comandos

- `make build` — Compila o PDF em `dist/linux-para-macos.pdf`.
- `make watch` — Recompila automaticamente ao salvar alterações.
- `make lint` — Executa `shellcheck`, `shfmt` e `plutil -lint` nos snippets.
- `make check` — Executa todos os linters, compila o PDF e valida metadados, tamanho (`< 10 MB`) e fidelidade de copy-paste via `pdftotext`.
- `make clean` — Remove `dist/`.

## Estrutura do Repositório

```text
/
├── main.typ                # Ponto de entrada, metadados e montagem dos capítulos
├── src/                    # Capítulos modulares (Cap. 1–8 e Apêndices A–C)
├── template/               # Design system Typst (tema, callouts, tabelas, livro)
├── snippets/               # Scripts .sh, .plist, Brewfile e flake.nix validados em CI
├── assets/                 # Diagramas vetoriais (SVG)
├── tests/                  # Automação de lint e verificação do PDF gerado
└── .github/workflows/      # CI: lint -> typst compile -> testes PDF -> release
```
