#import "../template/components.typ": callout, chapter-intro, code-snippet, compare-table

= Gerenciamento de Pacotes, Build e Gestão Declarativa <cap-pacotes>

#chapter-intro(
  [Substituir fluxos baseados em `apt`, `dnf` ou `pacman` e dominar tanto a abordagem híbrida com Homebrew quanto o provisionamento 100% declarativo com `nix-darwin` e Home Manager.],
  [
    - Xcode Command Line Tools (`xcode-select --install`) e Apple Clang vs. GCC
    - Homebrew em profundidade: `/opt/homebrew`, Formulae, Casks, `Brewfile` e `mas`
    - Gerenciadores de runtimes por projeto (`mise`, `uv`, `rustup`, `sdkman`)
    - Seção prática dedicada: `nix-darwin` + Home Manager com Nix Flakes
  ],
)

== Xcode Command Line Tools (`xcode-select`)

Equivalente ao metapacote `build-essential` do Debian/Ubuntu, o *Xcode Command Line Tools (CLT)* fornece compiladores, linker, `make`, `git`, SDK headers da plataforma e ferramentas Mach-O (`otool`, `codesign`, `lipo`) sem exigir o download completo da IDE Xcode (~15+ GB).

```bash
# Instalar o Xcode Command Line Tools
xcode-select --install

# Confirmar caminho ativo e SDK do macOS
xcode-select -p
xcrun --show-sdk-path
```

#callout("divergencia", title: "/usr/bin/gcc é um wrapper do Apple Clang")[
  Ao executar `gcc --version` no macOS recém-instalado, a saída revelará `Apple clang version ...`. O binário `/usr/bin/gcc` é um shim redirecionado para o Clang. Se um projeto C/C++ exigir extensões ou OpenMP específicos do GCC real, instale-o via `brew install gcc` e invoque explicitamente o binário versionado (ex.: `gcc-14`).
]

== Homebrew em Profundidade

O *Homebrew* é o gerenciador de pacotes padrão de fato no macOS. Em estações Apple Silicon (`arm64`), ele instala tudo isolado sob `/opt/homebrew` (sem precisar de `sudo`, pertencendo ao seu usuário), evitando qualquer conflito com binários do sistema protegidos pelo SIP.

=== Conceitos Fundamentais

- *Formulae:* Pacotes CLI, bibliotecas e servidores compilados ou baixados como pacotes pré-compilados (*Bottles*) em `/opt/homebrew/Cellar/` e linkados em `/opt/homebrew/bin/`.
- *Casks:* Aplicativos gráficos `.app`, fontes e drivers pré-compilados instalados em `/Applications/` e gerenciados em `/opt/homebrew/Caskroom/`.
- *Taps:* Repositórios Git externos com fórmulas/casks adicionais (análogos a PPAs ou COPR).
- *Integração com o shell:* Adicione `eval "$(/opt/homebrew/bin/brew shellenv)"` ao `~/.zprofile` para expor `/opt/homebrew/bin` e `/opt/homebrew/sbin` no `$PATH`.

#compare-table(
  columns: (0.85fr, 1.05fr, 1.1fr),
  headers: ([Operação], [Linux (`apt` / `dnf`)], [macOS (`brew`)]),
  [Instalar pacote CLI], [`sudo apt install ripgrep`], [`brew install ripgrep`],
  [Instalar app GUI], [`flatpak install` / `.deb`], [`brew install --cask ghostty`],
  [Buscar pacotes], [`apt search termo`], [`brew search termo`],
  [Atualizar índices e pacotes], [`sudo apt update && sudo apt upgrade`], [`brew update && brew upgrade`],
  [Remover pacote], [`sudo apt remove pkg`], [`brew uninstall pkg`],
  [Remover órfãos e cache], [`sudo apt autoremove && apt clean`], [`brew autoremove && brew cleanup`],
  [Inspecionar dependências], [`apt-cache depends pkg`], [`brew deps --tree pkg`],
  [Listar arquivos instalados], [`dpkg -L pkg`], [`brew list pkg`],
  [Diagnóstico de ambiente], [`apt --fix-broken install`], [`brew doctor`],
  [Gerenciar serviços], [`systemctl start redis`], [`brew services start redis`],
  [Estado declarativo], [Ansible / lista de pacotes], [`brew bundle dump` / `brew bundle install`],
)

=== Estado Declarativo com `Brewfile` e `mas-cli`

Para versionar todos os pacotes CLI, Casks e aplicativos da Mac App Store (via `mas`) em um único arquivo declarativo:

#code-snippet("snippets/Brewfile", lang: "ruby", title: "Brewfile base comentado: snippets/Brewfile")

```bash
# Gerar Brewfile a partir do estado atual da máquina
brew bundle dump --describe --file=~/Brewfile

# Verificar aderência e remover pacotes não listados (--cleanup)
brew bundle check --file=snippets/Brewfile
brew bundle cleanup --file=snippets/Brewfile
```

== Limitação de Pinning no Homebrew e Gerenciadores de Runtimes

O Homebrew opera como um repositório *rolling-release*: ele mantém sempre a versão mais recente das fórmulas e não oferece suporte robusto para fixar versões arbitrárias antigas de linguagens por projeto (embora `brew pin` evite upgrades acidentais de uma fórmula já instalada).

Para desenvolvimento poliglota reproduzível, delegue runtimes de linguagens para gerenciadores especializados declarados em `.mise.toml` ou `.tool-versions`:

- *`mise` (ou `asdf`):* Gerencia Node.js, Python, Go, Ruby, Terraform e ferramentas CLI por diretório de projeto.
- *`uv`:* Substituto ultrarrápido de `pip`, `venv` e `pyenv` para Python.
- *`rustup` e `sdkman`:* Padrões para toolchains Rust e ecossistema JVM.

== Seção Prática: Configuração Declarativa com `nix-darwin` + Home Manager

Para engenheiros vindos de *NixOS* ou times que buscam infraestrutura de estação de trabalho 100% reproduzível, auditável em Git e com *rollback* atômico por gerações, a combinação *Nix Flakes + `nix-darwin` + Home Manager* oferece um nível de controle equivalente ao NixOS sobre o macOS.

=== Decisão Arquitetural: `Brewfile` + Scripts vs. `nix-darwin`

#compare-table(
  columns: (0.9fr, 1.05fr, 1.05fr),
  headers: ([Critério], [Homebrew + `Brewfile` + Script], [`nix-darwin` + Home Manager]),
  [Curva de aprendizado], [Baixa (familiar para usuários `apt`/`dnf`)], [Moderada/Alta (linguagem Nix e Flakes)],
  [Reprodutibilidade de versões], [Rolling-release (versões mudam com o tempo)], [Pinada via `flake.lock` (bit-a-bit)],
  [Rollback do sistema], [Manual], [Atômico por geração (`darwin-rebuild`)],
  [Configuração do sistema], [Imperativa (`defaults write` + scripts)], [Declarativa (`system.defaults` + `sudo_local`)],
  [Apps GUI e Mac App Store], [Nativo via Casks e `mas`], [Híbrido (orquestra Homebrew por baixo)],
)

=== Instalação via Nix Flakes e Estrutura de Diretórios

A via recomendada hoje é instalar o Nix com suporte nativo a Flakes utilizando o *Determinate Nix Installer* (que configura o `nix-daemon` em volume APFS dedicado e resiste a atualizações do macOS) ou o instalador oficial com Flakes habilitados em `/etc/nix/nix.conf`.

Organize sua configuração versionada em `~/.config/nix-darwin/`:

```text
~/.config/nix-darwin/
├── flake.nix        # Entradas (nixpkgs, nix-darwin, home-manager) e hosts
├── flake.lock       # Versões exatas travadas (gerado automaticamente)
└── modules/         # Módulos opcionais (darwin.nix, home.nix)
```

=== Anatomia Prática do `flake.nix` (Modelo Híbrido)

No macOS, poucos aplicativos GUI são distribuídos diretamente no `nixpkgs` com suporte completo a Gatekeeper/atualizações nativas. A melhor prática é o *modelo híbrido*:

1. *`environment.systemPackages` e Home Manager:* Gerenciam todas as ferramentas CLI, shells, Git, SSH e variáveis XDG de forma pura e determinística.
2. *`homebrew` dentro do `nix-darwin`:* Declara `homebrew.casks` e `homebrew.masApps`, usando `onActivation.cleanup = "zap"` para garantir que apps removidos do `flake.nix` também sejam desinstalados.
3. *`system.defaults` e `security.pam`:* Substituem scripts imperativos de `defaults write` e habilitam Touch ID persistente no `sudo`.

#code-snippet("snippets/flake.nix", lang: "nix", title: "Flake híbrido completo: snippets/flake.nix")

=== Ciclo Operacional (`darwin-rebuild`)

Na primeira execução em um Mac limpo, inicialize via `nix run`; após isso, utilize o comando `darwin-rebuild` instalado no sistema:

```bash
# 1. Bootstrap inicial (primeira execução)
sudo nix run nix-darwin -- switch --flake ~/.config/nix-darwin#macbook-pro

# 2. Aplicar alterações futuras após editar o flake.nix
sudo darwin-rebuild switch --flake ~/.config/nix-darwin#macbook-pro

# 3. Atualizar dependências travadas no flake.lock
nix flake update --flake ~/.config/nix-darwin

# 4. Inspecionar gerações e executar rollback se algo quebrar
darwin-rebuild --list-generations
sudo darwin-rebuild switch --rollback

# 5. Liberar espaço removendo gerações antigas do Nix Store
nix-collect-garbage -d
```

=== Armadilhas Práticas do `nix-darwin` no macOS

#callout("seguranca", title: "Cuidados essenciais ao adotar nix-darwin")[
  - *Determinate Nix Installer:* Se você instalou o Nix via Determinate Systems, o daemon já é gerenciado externamente; defina `nix.enable = false;` no módulo `nix-darwin` para evitar conflito na ativação do `nix-daemon`.
  - *Atualizações do macOS:* Upgrades principais do macOS podem restaurar `/etc/zshrc` e `/etc/bashrc`, removendo o hook do Nix. Se o comando `nix` desaparecer após um update do sistema, execute novamente a ativação ou restaure o hook em `/etc/zshrc`.
  - *Ordem no `$PATH`:* O `nix-darwin` prioriza `/run/current-system/sw/bin` e `~/.nix-profile/bin` antes de `/opt/homebrew/bin`. Evite duplicar o mesmo binário CLI nos dois gerenciadores.
]
