# PRD v2.0: Guia de Adaptação Profunda Linux para macOS (PDF)

## 1. Visão Geral do Produto
* **Título Provisório:** *Linux para macOS: Guia Definitivo de Engenharia, Arquitetura e Operações*
* **Subtítulo:** *Mapeamento Técnico de GNU/Linux para Darwin/BSD em Estações Apple Silicon*
* **Formato do Entregável:** Documento técnico digital em PDF (otimizado para leitura em tela e impressão duplex A4), com sumário interativo, bookmarks hierárquicos, referências cruzadas internas e blocos de código com fidelidade garantida ao copiar/colar.
* **Linha de Base de Plataforma:** Apple Silicon (`arm64`) rodando **macOS 15 (Sequoia) ou superior**. Referências a Macs Intel (`x86_64`) aparecerão apenas em notas de compatibilidade ou contexto de Rosetta 2.
* **Proposta de Valor:** Eliminar o atrito na migração de estações de trabalho para profissionais proficientes em Linux (Debian/Ubuntu, RHEL/Fedora, Arch, NixOS), traduzindo modelos mentais, userland, arquitetura de segurança, rede, observabilidade e automação de GNU/Linux para macOS/Darwin/BSD — sem simplificações superficiais.

## 2. Público-Alvo, Personas e Modos de Uso

### Personas Primárias
1. **Engenheiro(a) de Software (Backend / Full-Stack / Systems):** Precisa configurar toolchains, compilar código nativo, lidar com diferenças POSIX/BSD em scripts de build, Git case-sensitivity e containers locais.
2. **Engenheiro(a) DevOps / SRE / Platform Engineer:** Depende de diagnósticos de rede, DNS, certificados, túneis SSH, gerenciamento de daemons (`launchd`), IaC de estação de trabalho (`Brewfile`, `nix-darwin`) e builds multi-arquitetura (`amd64`/`arm64`).
3. **SysAdmin / Arquiteto(a) de Soluções:** Busca equivalências diretas de administração de sistema, permissões, logs unificados, storage e troubleshooting de performance.

### Modos de Consumo do Documento
* **Onboarding Dia 1 (Leitura Sequencial):** Configurar uma máquina limpa do zero até um ambiente produtivo completo.
* **Referência Rápida de Bancada (Consulta via `Cmd+F` / Bookmarks / Cheat Sheet):** Resolver uma divergência específica em segundos durante o trabalho.

## 3. Escopo e Não-Objetivos

### Dentro do Escopo (In-Scope)
* Arquitetura Darwin/XNU, modelo de segurança (SIP, Gatekeeper, TCC, Code Signing) e APFS.
* Mapeamento operacional completo `Linux (GNU/systemd) → macOS (BSD/launchd)`.
* Automação reproduzível de ambiente: abordagem imperativa/híbrida (Homebrew, `Brewfile`, `defaults`, dotfiles, bootstrap script) e abordagem declarativa com **`nix-darwin` + Home Manager**.
* Observabilidade, debugging, rede, virtualização/containers e ergonomia voltada a teclado/CLI.

### Fora do Escopo (Out-of-Scope)
* Desenvolvimento de aplicativos nativos macOS/iOS (Swift, SwiftUI, Xcode IDE, App Store publishing).
* Fundamentos de Linux ou introdução à linha de comando (assume-se proficiência prévia em Linux).
* Administração corporativa de frotas via MDM (Jamf, Kandji, Intune).
* Suporte primário a hardware Intel legado ou ambientes Hackintosh.

## 4. Objetivos, Métricas de Sucesso e Critérios de Aceite

| Objetivo | Métrica / Critério Verificável | Método de Validação |
| :--- | :--- | :--- |
| **Redução do Ramp-up** | Profissional Linux consegue provisionar ambiente produtivo completo (shell, toolchains, SSH/Keychain, containers e ajustes de sistema) em **< 4 horas** em um macOS limpo. | Teste prático cronometrado em VM macOS limpa (ex.: Tart/UTM) seguindo o guia + Apêndice B. |
| **Cobertura Comparativa** | **100%** dos comandos e conceitos administrativos centrais com tabela ou bloco explícito `Linux → macOS`. | Checklist de auditoria editorial por capítulo. |
| **Confiabilidade dos Snippets** | **0 erros de sintaxe** em scripts shell, `.plist`, `Brewfile`, arquivos `.nix` e comandos apresentados. | Validação automatizada em CI (`shellcheck`, `plutil -lint`, `shfmt`, `nix-instantiate --parse` / `nixfmt` / `statix`) sobre arquivos-fonte importados no documento. |
| **Fidelidade de Copy-Paste** | **100%** dos blocos de código copiados do PDF compilado executam sem caracteres invisíveis, hifenização indevida ou glifos quebrados. | Teste de extração de texto (`pdftotext`) + testes manuais no Preview e Chrome PDF Viewer. |

## 5. Arquitetura de Conteúdo e Orçamento de Páginas

**Extensão alvo:** 105 a 135 páginas (equilíbrio entre profundidade técnica e portabilidade como referência).

### Capítulo 1: Arquitetura, Kernel, Segurança e APFS (~16 págs.)
* **Objetivo:** Estabelecer o modelo mental correto das diferenças estruturais entre Linux e Darwin/macOS.
* **Tópicos Obrigatórios:**
  * Kernel **XNU** (híbrido Mach + BSD + I/O Kit) vs. Kernel monolítico Linux.
  * **Userland BSD vs. GNU:** Origem histórica e consequências práticas.
  * **Modelo de Segurança em Camadas:**
    * **SIP (System Integrity Protection):** Diretórios protegidos, stripping de `DYLD_*` e por que `root`/`sudo` não têm acesso irrestrito.
    * **TCC (Transparency, Consent, and Control):** Permissões de privacidade (*Full Disk Access*, automação) e por que scripts/`cron`/`launchd` falham com `Operation not permitted`.
    * **Gatekeeper, Notarization e Quarentena:** Uso cirúrgico de `xattr -d com.apple.quarantine` e `spctl`.
    * **Code Signing em Apple Silicon:** Exigência de assinatura (inclusive *ad-hoc* via `codesign -s -`) para binários `arm64` sob pena de `SIGKILL`.
  * **Binários Mach-O vs. ELF:** Equivalências `otool -L` / `nm` / `install_name_tool` vs. `ldd` / `readelf` / `patchelf`.
  * **APFS vs. ext4/Btrfs/XFS:** Containers e volumes com espaço compartilhado, *Copy-on-Write* (`cp -c`), snapshots locais (`tmutil`), espaço purgável (*Purgeable Space* e por que `df` diverge do Finder), *case-insensitive, case-preserving* por padrão e **como criar um volume APFS Case-Sensitive dedicado (`~/Developer`) sem reparticionar o disco**.

### Capítulo 2: Hierarquia de Diretórios (FHS vs. Layout macOS) (~10 págs.)
* **Objetivo:** Mapear com precisão onde residem binários, bibliotecas, configurações, logs e dispositivos.
* **Tópicos Obrigatórios:**
  * Tabela comparativa completa (`FHS Linux → macOS`):
    * `/home/<user>` → `/Users/<user>`
    * `/etc` e `~/.config` → `/Library/Preferences`, `~/Library/Preferences`, `~/Library/Application Support` e adoção prática da especificação XDG (`XDG_CONFIG_HOME`).
    * `/usr/local/bin` e `/opt` → `/opt/homebrew/bin` (Apple Silicon), `/usr/local/bin`, `/Applications` e `~/Applications`.
    * `/var/log` e `journalctl` → `/var/log`, `~/Library/Logs` e **Unified Logging System** (`log show`, `log stream`, predicados).
    * `/mnt` e `/media` → `/Volumes` e montagem via `diskutil` / `hdiutil`.
    * `/proc` e `/sys` → Ausência de pseudo-filesystems; equivalentes via `sysctl`, `ioreg`, `system_profiler` e `vm_stat`.
  * Anatomia de bundles `.app` (`Contents/MacOS`, `Contents/Info.plist`, execução de binários internos via CLI).
  * Diferenças de notificações de filesystem: `inotify` vs. `FSEvents` / `kqueue` e limites de file descriptors (`ulimit -n`, `launchctl limit maxfiles`).

### Capítulo 3: Gerenciamento de Pacotes, Build e Gestão Declarativa (~18 págs.)
* **Objetivo:** Substituir fluxos de `apt`/`dnf`/`pacman` e cobrir tanto a abordagem imperativa/híbrida quanto a configuração 100% declarativa da estação de trabalho.
* **Tópicos Obrigatórios:**
  * **Xcode Command Line Tools (`xcode-select --install`):** Equivalente ao `build-essential` (`clang`, `git`, `make`, SDK headers) sem instalar o Xcode completo.
  * **Homebrew:** Arquitetura, prefixo `/opt/homebrew`, `eval "$(/opt/homebrew/bin/brew shellenv)"`, Formulae vs. Casks, serviços (`brew services`) e estado declarativo via `Brewfile` (`brew bundle dump/install/cleanup`).
  * **Tabela Comparativa:** `apt` / `dnf` / `pacman` → `brew` (instalação, busca, árvore de dependências, upgrade, autoremove, inspeção de arquivos instalados).
  * **Limitação de Pinning no Homebrew e Gerenciadores de Versão:** Por que o Homebrew é *rolling-release* e quando delegar runtimes de linguagens a `mise` (ou `asdf`), `uv`, `rustup` e `sdkman`.
  * **App Store via CLI:** Uso do `mas` (`mas-cli`) integrado ao `Brewfile`.
  * **Seção Prática Dedicada — Configuração Declarativa com `nix-darwin` + Home Manager:**
    * Quando escolher `nix-darwin` (reprodutibilidade estrita, histórico de gerações e rollback atômico para quem vem de NixOS ou quer IaC completo da máquina).
    * Instalação recomendada via **Nix Flakes** (Determinate Nix Installer vs. instalador oficial) e estrutura de um repositório de configuração.
    * Anatomia prática de um `flake.nix` mínimo e funcional (`nixpkgs`, `nix-darwin`, `home-manager`), incluído em `snippets/flake.nix`.
    * **Modelo Híbrido Nix + Homebrew:** Usando `nix-darwin` para gerenciar binários CLI reproduzíveis e declarando apps GUI/App Store via `homebrew.casks` e `homebrew.masApps` no próprio módulo Nix.
    * **Substituindo scripts `defaults write` por `system.defaults`:** Como declarar configurações de Dock, Finder, teclado e trackpad diretamente no módulo `nix-darwin`.
    * **Dotfiles e ambiente de usuário com Home Manager:** Gerenciamento declarativo de Zsh, Git, SSH e pacotes de usuário.
    * Ciclo operacional no dia a dia: aplicar mudanças (`darwin-rebuild switch --flake .`), listar gerações, fazer rollback e limpar store (`nix-collect-garbage -d`).

### Capítulo 4: Serviços, Daemons e Agendamento (`launchd` vs. `systemd`) (~14 págs.)
* **Objetivo:** Capacitar criação, migração, depuração e operação de serviços em background e tarefas agendadas.
* **Tópicos Obrigatórios:**
  * Arquitetura do `launchd` como PID 1 e domínios (`system`, `gui/<uid>`, `user/<uid>`).
  * Mapa de escopos:
    * `/System/Library/Launch{Daemons,Agents}` (protegido por SIP).
    * `/Library/LaunchDaemons` (serviços system-wide como `root`).
    * `/Library/LaunchAgents` e `~/Library/LaunchAgents` (equivalente a `systemd --user`).
  * Anatomia comparada lado a lado: Unit File (`.service` + `.timer`) vs. Property List (`.plist` XML) e validação com `plutil -lint`.
  * **Tabela de Equivalência CLI (Sintaxe Moderna):** `systemctl` (`start`, `stop`, `restart`, `enable`, `disable`, `status`, `daemon-reload`) → `launchctl` (`bootstrap`, `bootout`, `kickstart -k`, `enable`, `disable`, `print`) — explicitando a depreciação de `load`/`unload`.
  * Substituição de `cron` e `systemd-timers` via `StartInterval`, `StartCalendarInterval` e `WatchPaths`.
  * Depuração de serviços que não sobem (logs `StandardOutPath`/`StandardErrorPath`, permissões de arquivo, impacto do TCC).

### Capítulo 5: Processos, Memória Unificada, Observabilidade e Debugging (~14 págs.)
* **Objetivo:** Substituir o toolkit clássico de performance, inspeção e troubleshooting do Linux.
* **Tópicos Obrigatórios:**
  * Inspeção e controle de processos: `ps aux`, `pgrep`, `pkill`, `kill`, `killall` (diferenças reais de flags BSD vs. GNU `psmisc`) e `lsof -iTCP -sTCP:LISTEN -nP`.
  * Monitoramento de sistema: `Activity Monitor` (GUI), `top` (flags BSD como `-o cpu`/`-o mem`), `htop`/`btop`, `iostat`, `vm_stat`, e telemetria Apple Silicon (CPU P/E-cores, GPU, ANE, potência) com `powermetrics` (via `sudo`) e `macmon` (sem root).
  * **Gestão de Memória no macOS:** *Memory Pressure* (Verde/Amarelo/Vermelho), *Compressed Memory*, swap dinâmico em SSD, diferença de interpretação de memória "livre" vs. `free -h` e comportamento distinto em relação ao *OOM Killer* do Linux.
  * **Memória Unificada (Apple Silicon):** Impacto prático em compilação paralela, VMs/containers e inferência de LLMs locais.
  * **Tracing e Debugging (Onde está o `strace`?):** Mapeamento `strace`/`ltrace`/`perf`/`gdb` → `fs_usage`, `dtruss`/`dtrace` (e restrições de SIP), `sample`, `spindump`, `xctrace` (Instruments CLI) e `lldb`.

### Capítulo 6: Terminal, Shell e Incompatibilidades GNU vs. BSD (~14 págs.)
* **Objetivo:** Evitar quebras silenciosas em scripts e padronizar um ambiente de terminal de alta produtividade.
* **Tópicos Obrigatórios:**
  * **Zsh padrão vs. Bash 3.2 congelado:** Motivo histórico (GPLv3), impacto em scripts que dependem de Bash 4+/5+ (arrays associativos, `mapfile`), e como instalar Bash moderno via Homebrew + uso correto de `#!/usr/bin/env bash`.
  * **Catálogo de Armadilhas CLI (BSD vs. GNU):**
    * `sed -i ''` vs. `sed -i`
    * `cp -R dir/ dest` (semântica da barra final)
    * `tar` (`bsdtar` vs. `gnutar` e `COPYFILE_DISABLE=1` para suprimir arquivos `._*`)
    * `xargs` (execução em entrada vazia e limites de `-I`)
    * `grep`, `awk`, `find` (caminho obrigatório antes de flags), `date` (`-v` / `-j` vs. `-d`), `stat` (`-f` vs. `-c`), `readlink -f` / `realpath`.
  * **Estratégias de Mitigação:** Quando instalar `coreutils`, `gnu-sed`, `grep`, `findutils`, `gnu-tar` e colocá-los no `$PATH` (prós e riscos de quebrar scripts de sistema) vs. escrever scripts POSIX portáveis.
  * Integração com o Desktop: `pbcopy`/`pbpaste` vs. `xclip`/`wl-copy`; `open` vs. `xdg-open`; `caffeinate` vs. `systemd-inhibit`; `mdfind`/`mdls` (Spotlight via CLI).
  * Stack moderna de terminal: Emuladores nativos/GPU (Ghostty, WezTerm, Kitty, Alacritty, iTerm2), `tmux` e otimização de startup do Zsh.

### Capítulo 7: Automação do Sistema, Rede, Credenciais e Ergonomia (~14 págs.)
* **Objetivo:** Viabilizar "Infrastructure-as-Code" da estação de trabalho, diagnóstico de rede sem surpresas e ergonomia fluida.
* **Tópicos Obrigatórios:**
  * **Sistema de Preferências (`defaults`):** Leitura, escrita, domínios (`NSGlobalDomain`), backup/diff de configurações e reinício de processos afetados (`Finder`, `Dock`, `SystemUIServer`).
  * **Rede e DNS (Pegadinhas Críticas):**
    * `networksetup`, `ifconfig` vs. `ip a`, `netstat`/`lsof` vs. `ss`, `route`.
    * Resolução DNS: por que `/etc/resolv.conf` não governa a maioria das aplicações; diagnóstico com `scutil --dns`, flush de cache (`dscacheutil -flushcache && sudo killall -HUP mDNSResponder`) e **split-DNS nativo via `/etc/resolver/<domínio>`**.
    * Loopback `lo0`: por que `127.0.0.2+` não responde por padrão e como adicionar aliases.
  * **Firewall, SSH e Autenticação:**
    * Packet Filter (`pf`/`pfctl`) e Application Firewall (`socketfilterfw`) vs. `iptables`/`nftables`/`ufw`.
    * Integração SSH + Keychain (`UseKeychain yes`, `AddKeysToAgent yes`, `ssh-add --apple-use-keychain`), CLI `security` e `pinentry-mac` para GPG.
    * **Touch ID no `sudo` de forma persistente:** Configuração via `/etc/pam.d/sudo_local` (sobrevive a atualizações do macOS).
  * **Ergonomia, Teclado e Janelas:**
    * Mapa mental `Command` vs. `Control` (e atalhos Emacs/readline nativos em todo o macOS).
    * Remapeamento sem dependências via `hidutil` (Caps Lock → Ctrl/Esc) vs. Karabiner-Elements; nota prática para layouts ABNT2 / US-International.
    * Tiling Window Managers: AeroSpace e Yabai vs. i3/Sway/Hyprland (incluindo o que exige ou não desabilitar SIP).

### Capítulo 8: Containers, Virtualização e Arquitetura ARM64 (~12 págs.)
* **Objetivo:** Dominar o ecossistema de containers Linux e VMs no macOS com máxima performance e mínima fricção.
* **Tópicos Obrigatórios:**
  * Por que containers Linux exigem uma micro-VM no macOS (`Virtualization.framework` + `vz` / Hypervisor).
  * **Matriz Comparativa de Runtimes:** Docker Desktop vs. OrbStack vs. Colima (Lima) vs. Podman (licenciamento, consumo de RAM/bateria, integração DNS/rede, suporte a Kubernetes e performance de I/O).
  * **I/O de Volumes:** VirtioFS vs. bind mounts nativos Linux, estratégias de cache e padrões de mitigação para monorepos pesados (`node_modules`, `target/`, `vendor/`).
  * **Builds Multi-Arch e Emulação:** `docker buildx`, execução de imagens `linux/amd64` em Apple Silicon via **Rosetta 2 dentro da VM Linux** vs. QEMU, e armadilhas comuns em CI/CD.
  * VMs Linux locais leves para testes reais (Lima, Tart, UTM).

### Apêndices (~12 págs.)
* **Apêndice A — *Cheat Sheet* de Bolso (2 páginas / 1 folha frente-e-verso imprimível):** Referência ultra-densa `Linux → macOS` agrupada por domínio (Pacotes, Serviços, Processos, Rede, Arquivos, Clipboard/Sistema).
* **Apêndice B — Script de Bootstrap Idempotente e Comentado:** Fluxo completo e seguro de provisionamento inicial (Xcode CLT + Homebrew + `Brewfile` enxuto + Zsh + SSH Keychain + Touch ID `sudo_local` + `defaults` essenciais).
* **Apêndice C — Playbook de Troubleshooting (Top 15 Erros na Migração):** Sintoma → Causa Raiz → Solução imediata (ex.: `Operation not permitted` do TCC, `Code Signature Invalid`, `sed: invalid command code`, colisão de case no Git, `._*` em tarballs, `DYLD_LIBRARY_PATH` ignorado, DNS VPN não resolvido, `127.0.0.2` inacessível).

---

## 6. Requisitos Funcionais e Padrões Editoriais
* **RF01 — Blocos Comparativos Padronizados:** Todo comando ou conceito administrativo central deve usar tabela de duas colunas (`Linux (GNU/systemd)` | `macOS (BSD/launchd)`) ou blocos de código emparelhados.
* **RF02 — Sistema Semântico de Callouts:** Quatro tipos visuais padronizados (com ícone + cor acessível + rótulo textual explícito para impressão P&B):
  * `[DIVERGÊNCIA CRÍTICA]`: Mesmo comando/conceito com comportamento incompatível ou risco de perda de dados (ex.: `sed -i`, `cp -R dir/`, `tar`).
  * `[APPLE SILICON]`: Especificidades de ARM64, `/opt/homebrew`, assinatura de código ou Memória Unificada.
  * `[SEGURANÇA / SIP / TCC]`: Bloqueios de integridade, privacidade ou permissões que afetam `root` e automações.
  * `[DICA DE PRODUTIVIDADE]`: Atalhos, ferramentas nativas ou otimizações de fluxo.
* **RF03 — Fonte Única de Verdade para Código (Single Source of Truth):** Scripts longos, arquivos `.plist`, `Brewfile` e `flake.nix` residem em arquivos reais dentro de `snippets/` no repositório, validados por linters em CI (`shellcheck`, `plutil -lint`, `shfmt`, `nix-instantiate --parse` / `nixfmt` / `statix`) e **incluídos diretamente** via função nativa `read("snippets/...")` do Typst (evitando divergência entre código testado e código publicado).
* **RF04 — Convenções Tipográficas de Código:** Proibido uso de aspas curvas (`“”`), travessões longos em flags (`–` no lugar de `--`) ou hifenização automática dentro de blocos de código.
* **RF05 — Consistência Terminológica:** Manter termos técnicos consagrados em inglês (*daemon*, *userland*, *keychain*, *formulae*, *casks*, *bind mount*, *flakes*) com explicação clara na primeira ocorrência, acompanhados de um mini-glossário quando necessário.

## 7. Requisitos Não-Funcionais (Design, PDF e Pipeline Typst)
* **RNF01 — Layout e Paginação:**
  * Formato **A4** (`210mm × 297mm`), margens `20mm` (superior/inferior) e `18mm` (laterais).
  * Regras estritas de paginação implementadas nativamente em Typst: `block(breakable: false)` em callouts, blocos de código curtos (< 25 linhas) e tabelas compactas; prevenção de títulos órfãos (`sticky: true` nos headings); repetição automática de cabeçalho (`table.header(repeat: true)`) em tabelas que cruzam páginas.
  * Cabeçalho e rodapé dinâmicos com título do capítulo atual, versão do documento e `Página X de Y`.
* **RNF02 — Tipografia, Cor e Acessibilidade:**
  * Corpo: Sans-serif de alta legibilidade (`Inter` ou `IBM Plex Sans`), `10pt–10.5pt`, entrelinha `1.45`.
  * Código: Monospace com distinção inequívoca entre `0`/`O` e `1`/`l`/`I` (`JetBrains Mono` ou `IBM Plex Mono`), `8.5pt–9pt`, **ligaduras desativadas (`text(features: (calt: 0))`)** para garantir copiar/colar 100% fiel.
  * *Syntax highlighting* nativo do Typst para `bash`/`zsh`, `xml` (`.plist`), `yaml`, `json`, `toml` e `nix`.
  * Paleta de cores com contraste mínimo **WCAG AA (4.5:1)** e distinção preservada em impressão escala de cinza.
* **RNF03 — Navegação Digital e Metadados:**
  * PDF 1.7 (ou PDF/UA quando suportado pelo Typst), fontes embutidas (*subsetting*), tamanho final **< 10 MB**.
  * Metadados completos via `#set document(...)` (Título, Autor, Versão SemVer, Data de build, Versão-alvo do macOS, Palavras-chave).
  * Árvore de marcadores (*PDF Outline*) até `H3` e links clicáveis para sumário, referências cruzadas (`Ver Cap. 4.3`) e documentação oficial (Apple Developer, Homebrew, Nix/nix-darwin, man pages).
* **RNF04 — Pipeline de Build e Arquitetura do Repositório (Typst):**
  * **Motor de Compilação Oficial:** **Typst** (compilação sub-segundo, inclusão nativa de arquivos externos via `read("snippets/...")`, controle preciso de paginação e cabeçalhos repetíveis).
  * **Estrutura do repositório:**
    ```text
    /
    ├── main.typ            # Ponto de entrada, metadados (#set document) e montagem dos capítulos
    ├── src/                # Capítulos modulares (.typ)
    ├── template/           # Estilos, callouts, paleta, tipografia e helpers Typst (.typ)
    ├── snippets/           # Scripts .sh, .plist, Brewfile e flake.nix validados em CI
    ├── assets/             # Diagramas vetoriais (SVG)
    ├── tests/              # Scripts de lint e verificação do PDF gerado (pdftotext, bookmarks)
    └── .github/workflows/  # CI: lint (shell/nix/xml) -> typst compile -> testes PDF -> release
    ```

## 8. Riscos, Premissas e Estratégia de Manutenção

| Risco | Impacto | Mitigação |
| :--- | :--- | :--- |
| **Obsolescência por releases anuais do macOS** (mudanças em `launchctl`, `defaults`, TCC, PAM) | Médio/Alto | Exibir selo de versão testada na capa (`Testado em macOS 15.x / Apple Silicon`), adotar SemVer (`v1.0`, `v1.1`) e manter um checklist anual de regressão. |
| **Quebra de comandos ao copiar do PDF** | Alto | Desativar ligaduras (`calt: 0`), testar extração automatizada com `pdftotext` no CI e manter todos os scripts completos em `snippets/`. |
| **Escopo inflado ("livro enciclopédico")** | Médio | Respeitar o orçamento de páginas por capítulo e delegar aprofundamentos periféricos a links oficiais. |

## 9. Plano de Entregas (Milestones)
1. **M1 — Fundação & Pipeline Typst:** Criação de `main.typ` e `template/*.typ` (design system, tipografia, callouts, tabelas comparativas, `calt: 0`) e workflow de CI com validação de snippets e compilação automática do PDF via `typst compile`.
2. **M2 — Núcleo Operacional (Caps. 1–4 + Apêndice B):** Arquitetura/Segurança/APFS, FHS, Pacotes + seção prática de `nix-darwin` (com `snippets/flake.nix`), `launchd` e script de bootstrap validado em macOS limpo.
3. **M3 — Engenharia Avançada (Caps. 5–8 + Apêndices A e C):** Processos/Debugging, GNU vs. BSD, Rede/Automação/Ergonomia, Containers ARM64, Cheat Sheet e Troubleshooting.
4. **M4 — QA Técnico & Release v1.0:** Revisão técnica completa em máquina Apple Silicon limpa, teste automatizado e manual de copy-paste, revisão ortográfica/terminológica, otimização do PDF e publicação da v1.0.
