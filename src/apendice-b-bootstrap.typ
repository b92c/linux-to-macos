#import "../template/components.typ": callout, code-snippet

= Script de Bootstrap Idempotente e Comentado <apendice-b>

Este apêndice consolida o fluxo inicial de provisionamento de uma estação Apple Silicon limpa (macOS 15+ Sequoia) usando a abordagem *Homebrew + `Brewfile` + `defaults`*. Caso opte pelo fluxo 100% declarativo, utilize o `flake.nix` apresentado no Capítulo 3.

== Pré-requisitos e Modo de Execução

O script `snippets/bootstrap.sh` é *idempotente* (pode ser reexecutado com segurança) e suporta três flags opcionais:

- `--dry-run`: Exibe todas as operações sem modificar o sistema.
- `--skip-defaults`: Instala toolchains, Homebrew, Touch ID e SSH, pulando ajustes visuais do Finder/Dock.
- `--brewfile <caminho>`: Aponta para um `Brewfile` customizado.

```bash
# 1. Simular execução sem alterar nada
./snippets/bootstrap.sh --dry-run

# 2. Executar provisionamento completo
./snippets/bootstrap.sh
```

#callout("seguranca", title: "Primeira execução e Xcode Command Line Tools")[
  Se o Xcode Command Line Tools ainda não estiver instalado, o macOS abrirá uma janela gráfica de confirmação e o script encerrará graciosamente. Conclua o download e execute `./snippets/bootstrap.sh` novamente para continuar a partir do Homebrew.
]

== Código Completo (`snippets/bootstrap.sh`)

#code-snippet("snippets/bootstrap.sh", lang: "bash", title: "Bootstrap idempotente: snippets/bootstrap.sh")

== Checklist de Verificação Pós-Bootstrap

Após abrir uma nova aba do terminal (para carregar `~/.zprofile`), valide o ambiente com os comandos abaixo:

```bash
xcode-select -p           # Esperado: /Library/Developer/CommandLineTools
brew doctor               # Esperado: Your system is ready to brew.
sudo -v                   # Deve solicitar Touch ID sem digitar senha
ssh-add --apple-load-keychain && ssh-add -l
mise --version
```
