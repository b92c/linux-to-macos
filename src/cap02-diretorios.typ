#import "../template/components.typ": callout, chapter-intro, compare-table

= Hierarquia de Diretórios (FHS vs. Layout macOS) <cap-diretorios>

#chapter-intro(
  [Mapear exatamente onde residem binários, bibliotecas, arquivos de configuração, logs e dispositivos no macOS em comparação ao Filesystem Hierarchy Standard (FHS) do Linux.],
  [
    - Tabela comparativa completa `FHS Linux → macOS` e Firmlinks
    - Hierarquia `/Library`, `~/Library` e adoção da especificação XDG
    - Unified Logging System (`log show` / `log stream`) vs. `journalctl`
    - Substitutos de `/proc` e `/sys` (`sysctl`, `ioreg`, `system_profiler`, `vm_stat`)
    - Anatomia de bundles `.app` e limites de descritores (`FSEvents` / `ulimit -n`)
  ],
)

== Mapeamento Completo FHS → macOS

O macOS preserva os diretórios POSIX tradicionais (`/bin`, `/sbin`, `/usr`, `/etc`, `/var`, `/tmp`), porém muitos são links simbólicos para `/private/*` (`/etc -> private/etc`, `/var -> private/var`, `/tmp -> private/tmp`) e a maior parte dos aplicativos e configurações do usuário vive fora da árvore POSIX clássica, nos diretórios `/Applications`, `/Library` e `~/Library`.

#compare-table(
  columns: (0.85fr, 1.0fr, 1.15fr),
  headers: ([Finalidade], [Linux (FHS)], [macOS (Darwin)]),
  [Home do usuário], [`/home/<user>`], [`/Users/<user>`],
  [Configurações do sistema], [`/etc`], [`/etc` (CLI POSIX) e `/Library/Preferences`],
  [Configurações do usuário], [`~/.config` (XDG)], [`~/Library/Preferences`, `~/Library/Application Support` e `~/.config`],
  [Binários do sistema], [`/bin`, `/sbin`, `/usr/bin`], [`/bin`, `/sbin`, `/usr/bin` (protegidos por SIP / SSV)],
  [Pacotes de terceiros (CLI)], [`/usr/local/bin`, `/opt`], [`/opt/homebrew/bin` (Apple Silicon), `/usr/local/bin`],
  [Aplicações GUI], [`/usr/share/applications`, `/opt`], [`/Applications` e `~/Applications` (bundles `.app`)],
  [Logs e auditoria], [`/var/log`, `journalctl`], [`/var/log`, `~/Library/Logs`, `log show` / `log stream`],
  [Caches de usuário], [`~/.cache`], [`~/Library/Caches` (e `~/.cache` para CLI)],
  [Pontos de montagem], [`/mnt`, `/media`], [`/Volumes` (gerenciado via `diskutil` / `hdiutil`)],
  [Pseudo-FS kernel/hardware], [`/proc`, `/sys`], [Ausentes; usar `sysctl`, `ioreg`, `system_profiler`, `vm_stat`],
  [Arquivos temporários], [`/tmp`, `/var/tmp`], [`/tmp` (`-> private/tmp`), `$TMPDIR` (isolado por usuário)],
  [Dispositivos], [`/dev` (`udev`)], [`/dev` (`devfs` dinâmico via I/O Kit)],
)

#callout("dica", title: "Firmlinks entre o volume de Sistema e o volume Data")[
  Desde o macOS Catalina, a raiz `/` é montada como um volume somente leitura (SSV). Diretórios graváveis como `/Users`, `/Applications`, `/Library` e `/opt` residem fisicamente em `/System/Volumes/Data` e são fundidos de forma transparente na raiz através de *firmlinks* do APFS.
]

== Hierarquia `/Library`, `~/Library` e Especificação XDG

O macOS resolve configurações e recursos seguindo uma ordem de precedência de domínios:

1. *Usuário (`~/Library/`):* Preferências pessoais (`Preferences/*.plist`), dados persistentes de apps (`Application Support/`), logs (`Logs/`), caches (`Caches/`) e agentes (`LaunchAgents/`).
2. *Local / Máquina (`/Library/`):* Configurações válidas para todos os usuários do Mac (`/Library/Preferences/`, `/Library/LaunchDaemons/`).
3. *Rede (`/Network/Library/`):* Domínios corporativos em rede (raramente usado hoje).
4. *Sistema (`/System/Library/`):* Recursos originais da Apple protegidos pelo SIP.

Arquivos `.plist` em `Preferences/` geralmente são armazenados em formato binário para leitura rápida. Para inspecioná-los ou convertê-los para XML legível em terminal, utilize `plutil -p arquivo.plist` ou `plutil -convert xml1 arquivo.plist`.

Embora aplicativos nativos Cocoa utilizem `~/Library/`, ferramentas CLI modernas portadas do Linux (`neovim`, `git`, `ripgrep`, `gh`, `starship`, `mise`) respeitam a especificação XDG se você exportar `XDG_CONFIG_HOME="$HOME/.config"`, `XDG_DATA_HOME="$HOME/.local/share"` e `XDG_CACHE_HOME="$HOME/.cache"` no seu `~/.zshenv` ou `~/.zshrc`.

== Unified Logging System vs. `journalctl`

O macOS centraliza logs do kernel, daemons e aplicativos no *Unified Logging System*, armazenando eventos estruturados em memória e em arquivos binários `.tracev3` sob `/var/db/diagnostics/`.

#compare-table(
  columns: (0.9fr, 1.0fr, 1.1fr),
  headers: ([Operação], [Linux (`journalctl`)], [macOS (`log`) / Arquivos]),
  [Streaming em tempo real], [`journalctl -f`], [`log stream --level info`],
  [Filtrar por serviço/processo], [`journalctl -u nginx -f`], [`log stream --predicate 'process == "nginx"'`],
  [Janela temporal recente], [`journalctl --since "15 min ago"`], [`log show --last 15m --style compact`],
  [Filtrar por severidade], [`journalctl -p err`], [`log show --predicate 'messageType == error' --last 1h`],
  [Logs de crash de processos], [`coredumpctl list`], [`~/Library/Logs/DiagnosticReports/*.ips`],
)

== Sem `/proc` nem `/sys`: Consultando Hardware e Kernel

Como o Darwin não monta `/proc` nem `/sys`, a inspeção de hardware, memória, CPU e energia é feita por utilitários dedicados que consultam o XNU e o I/O Kit:

#compare-table(
  columns: (0.9fr, 1.0fr, 1.1fr),
  headers: ([Informação], [Linux], [macOS]),
  [Modelo e núcleos de CPU], [`cat /proc/cpuinfo` / `lscpu`], [`sysctl -a | grep machdep.cpu` / `sysctl hw.ncpu`],
  [Memória física e páginas], [`cat /proc/meminfo` / `free -h`], [`sysctl hw.memsize` / `vm_stat` / `memory_pressure`],
  [Load average e uptime], [`cat /proc/loadavg` / `uptime`], [`sysctl vm.loadavg` / `uptime`],
  [Discos e partições], [`lsblk -f`], [`diskutil list` / `diskutil apfs list`],
  [Dispositivos USB / PCI], [`lsusb` / `lspci`], [`system_profiler SPUSBDataType` / `ioreg -p IOUSB`],
  [Energia e bateria], [`upower` / `/sys/class/power_supply`], [`pmset -g batt` / `pmset -g thermlog`],
)

== Anatomia de Bundles `.app`

Aplicações gráficas no macOS não são arquivos binários únicos: são diretórios especiais com extensão `.app` que o Finder exibe como um único item.

```text
Ghostty.app/
└── Contents/
    ├── Info.plist          # Metadados (CFBundleIdentifier, versão, URL schemes)
    ├── MacOS/
    │   └── ghostty         # Binário Mach-O executável principal
    ├── Resources/          # Ícones (.icns), traduções e assets
    ├── Frameworks/         # Bibliotecas .dylib/.framework embutidas
    └── _CodeSignature/     # Assinatura criptográfica do bundle
```

Isso permite invocar o binário CLI embutido de um app diretamente (ex.: `/Applications/Visual\ Studio\ Code.app/Contents/Resources/app/bin/code`) ou abrir o app passando argumentos pela linha de comando com `open -a "Ghostty" --args --working-directory="$PWD"`.

== Eventos de Filesystem e Limites de Descritores

Ferramentas de watch em Linux usam `inotify` (ajustado via `fs.inotify.max_user_watches`). No macOS, watchers modernos utilizam a API *FSEvents* (monitoramento eficiente de árvores de diretórios no nível do kernel) ou *kqueue* (para descritores individuais).

Em monorepos extensos ou clusters locais de containers, o limite padrão de descritores abertos por processo pode ser insuficiente. Verifique e eleve os limites da sessão atual com:

```bash
# Consultar limites atuais de descritores de arquivo
ulimit -n
launchctl limit maxfiles

# Elevar limite na sessão atual do shell
ulimit -n 65536
```
