#import "../template/components.typ": callout, chapter-intro, code-compare, code-snippet, compare-table

= Terminal, Shell e Incompatibilidades GNU vs. BSD <cap-terminal>

#chapter-intro(
  [Evitar quebras silenciosas em scripts herdados do Linux e padronizar um ambiente de terminal moderno e produtivo no macOS.],
  [
    - Zsh padrão vs. Bash 3.2 congelado por licença GPLv3 e ordem de leitura de dotfiles
    - Catálogo completo de armadilhas CLI (BSD vs. GNU): `sed`, `cp`, `tar`, `xargs`, `find`, `date`, `stat`
    - Estratégias de mitigação: ferramentas GNU via Homebrew vs. scripts POSIX portáveis
    - Integração desktop via CLI (`pbcopy`, `pbpaste`, `open`, `caffeinate`, `mdfind`)
    - Emuladores de terminal modernos, `tmux` e profiling de startup do Zsh
  ],
)

== Zsh Padrão vs. Bash 3.2 Congelado

Desde o macOS Catalina, o shell interativo padrão é o *Zsh* (`/bin/zsh`). O Bash continua presente em `/bin/bash`, mas congelado na versão *3.2.57* (última versão sob licença GPLv2, antes da adoção da GPLv3 pela Apple ser evitada).

Scripts iniciados com `#!/bin/bash` que utilizam recursos do Bash 4+/5+ — como arrays associativos (`declare -A`), `mapfile`/`readarray`, `|&` ou `${var,,}` — falharão no `/bin/bash` nativo.

- *Solução para estações de trabalho:* Instale o Bash atualizado com `brew install bash` (`/opt/homebrew/bin/bash`) e utilize o shebang portável `#!/usr/bin/env bash`.
- *Solução para scripts distribuídos:* Escreva em POSIX `sh` (`#!/bin/sh`) ou teste explicitamente contra Bash 3.2 no CI.

=== Ordem de Carregamento de Arquivos no Zsh

Ao migrar do Bash (`~/.bashrc` / `~/.bash_profile`), respeite a ordem em que o Zsh lê os arquivos de inicialização:

1. `~/.zshenv` — Lido em *todas* as invocações (inclusive scripts não-interativos). Ideal para variáveis `XDG_*` e `COPYFILE_DISABLE`.
2. `~/.zprofile` — Lido apenas em _login shells_. Ideal para `eval "$(/opt/homebrew/bin/brew shellenv)"`.
3. `~/.zshrc` — Lido em _shells interativos_. Ideal para aliases, prompt, completions e plugins.
4. `~/.zlogin` — Lido após `~/.zshrc` em login shells.

== Catálogo Completo de Armadilhas CLI (BSD vs. GNU)

#callout("divergencia", title: "As 4 divergências que mais quebram scripts Linux no macOS")[
  1. *`sed -i`:* No BSD exige argumento de extensão de backup obrigatório (`sed -i '' 's/a/b/g' arq`). Sem `''`, o BSD interpreta a expressão `s/a/b/g` como extensão e falha ou corrompe argumentos.
  2. *`cp -R dir/ dest/`:* A barra final em `dir/` no BSD copia apenas os _arquivos internos_ de `dir` para `dest/`, enquanto no GNU copia o diretório `dir` inteiro. Omita a barra final (`cp -R dir dest/`) para comportamento idêntico.
  3. *`tar` (`bsdtar`):* Por padrão o `tar` do macOS grava atributos estendidos e resource forks como arquivos fantasmas `._*` dentro do tarball. Exporte `COPYFILE_DISABLE=1` ao empacotar artefatos para servidores Linux.
  4. *`xargs`:* No BSD, `xargs` não executa o comando se a entrada padrão estiver vazia (equivalente ao `xargs -r` do GNU), mas limites de tamanho de argumento com `-I` diferem.
]

#compare-table(
  columns: (0.65fr, 1.15fr, 1.2fr),
  headers: ([Utilitário], [Linux (GNU coreutils)], [macOS (BSD userland)]),
  [`sed`], [`sed -i 's/a/b/g' arq`], [`sed -i '' 's/a/b/g' arq`],
  [`cp`], [`cp -a src/ dst/`], [`cp -R src dst/` (sem barra final em `src`)],
  [`tar`], [`tar czf app.tgz dir/`], [`COPYFILE_DISABLE=1 tar czf app.tgz dir/`],
  [`find`], [`find -name '*.log'` (caminho implícito `.`)], [`find . -name '*.log'` (caminho obrigatório antes de flags)],
  [`date`], [`date -d '2 days ago' +%F`], [`date -v-2d +%F` (e `-j -f` para parsing)],
  [`stat`], [`stat -c '%s %n' arq`], [`stat -f '%z %N' arq`],
  [`readlink`], [`readlink -f ./link`], [`realpath ./link` (ou `readlink -f` no macOS 12.3+)],
  [`grep`], [`grep -P '\d+' arq` (PCRE)], [`grep -E '[0-9]+' arq` (`-P` ausente no BSD grep)],
  [`df`], [`df -h --total`], [`df -h` (flags longas ausentes; APFS ignora *Purgeable*)],
  [`base64`], [`base64 -w 0 arq` (sem quebra de linha)], [`base64 -i arq` (já emite linha única por padrão)],
)

#code-compare(
  ```bash
  # Editar arquivo in-place
  sed -i 's/foo/bar/g' config.txt

  # Data relativa (ontem em ISO-8601)
  date -d 'yesterday' +%F

  # Empacotar sem metadados extras
  tar czf release.tar.gz dist/
  ```,
  ```bash
  # Editar arquivo in-place (BSD)
  sed -i '' 's/foo/bar/g' config.txt

  # Data relativa (BSD)
  date -v-1d +%F

  # Empacotar sem arquivos AppleDouble (._*)
  COPYFILE_DISABLE=1 tar czf release.tar.gz dist/
  ```,
)

== Estratégias de Mitigação

Existem duas abordagens para lidar com as diferenças GNU vs. BSD:

1. *Abordagem Híbrida Segura (Recomendada):* Instale `coreutils`, `gnu-sed`, `gnu-tar`, `findutils` e `grep` via Homebrew, mas *não* sobrescreva `/usr/bin` no `$PATH` global — use os comandos prefixados (`gsed`, `gtar`, `gdate`, `gfind`) quando precisar de sintaxe GNU interativa. Sobrescrever `/bin` e `/usr/bin` via `libexec/gnubin` no `$PATH` pode quebrar scripts internos do macOS ou instaladores que esperam flags BSD.
2. *Scripts Portáveis:* Para scripts de equipe compartilhados entre Linux e macOS, prefira `perl -i -pe` ou Python no lugar de `sed -i`, evite `grep -P` e mantenha `COPYFILE_DISABLE=1` no ambiente.

#code-snippet("snippets/macos-env.sh", lang: "bash", title: "Ambiente base Zsh/Bash: snippets/macos-env.sh")

== Integração Desktop via CLI

- *Clipboard (`pbcopy` / `pbpaste`):* Substituem `xclip -sel clip` e `wl-copy` nativamente (`cat id_ed25519.pub | pbcopy`).
- *Abrir arquivos, URLs e apps (`open`):* Substitui `xdg-open`. Suporta `open .` (abre no Finder), `open -a "Ghostty" .`, `open -R arquivo` (revela no Finder) e `open https://...`.
- *Prevenir suspensão (`caffeinate`):* Substitui `systemd-inhibit`. Use `caffeinate -dims make build` para manter o Mac acordado apenas enquanto o comando estiver em execução.
- *Busca indexada (`mdfind` / `mdls`):* Interface CLI do Spotlight para buscas instantâneas por nome ou metadados sem percorrer o disco com `find`.

== Stack Moderna de Terminal e Multiplexadores

Emuladores acelerados por GPU como *Ghostty*, *WezTerm*, *Kitty* e *Alacritty* oferecem latência mínima no macOS (além do clássico *iTerm2*). No `tmux`, habilite `set -g set-clipboard on` para integração direta via OSC 52 em sessões locais e SSH. Caso o startup do Zsh fique lento ao adicionar plugins, meça o tempo de cada etapa inserindo `zmodload zsh/zprof` no topo do `~/.zshrc` e `zprof` no final.
