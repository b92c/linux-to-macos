#import "../template/components.typ": callout, chapter-intro, code-compare, code-snippet, compare-table

= Arquitetura, Kernel, Segurança e APFS <cap-arquitetura>

#chapter-intro(
  [Estabelecer o modelo mental correto das diferenças estruturais entre GNU/Linux e Darwin/macOS em Apple Silicon, eliminando suposições herdadas do kernel Linux e de permissões POSIX tradicionais.],
  [
    - Kernel híbrido XNU (Mach + BSD + I/O Kit) vs. Kernel monolítico Linux
    - Userland BSD vs. GNU e estabilidade de ABI (`libSystem` vs. `glibc`)
    - Segurança em camadas: SIP, TCC, Gatekeeper, Notarization e Code Signing ARM64
    - Binários Mach-O vs. ELF (`otool`, `nm`, `install_name_tool`, `lipo`)
    - APFS vs. ext4/Btrfs/XFS: Containers, Firmlinks, `cp -c`, snapshots e volume Case-Sensitive
  ],
)

== Kernel XNU vs. Kernel Monolítico Linux

Enquanto uma distribuição Linux combina o kernel monolítico Linux com o userland GNU e o `systemd`, o macOS apoia-se no *Darwin* — um sistema operacional de base aberta construído em torno do kernel híbrido *XNU* (_X is Not Unix_), acoplado a um userland derivado de BSD e aos frameworks proprietários da Apple (Cocoa, Quartz, Metal).

#figure(
  image("/assets/xnu-vs-linux.svg", width: 100%),
  caption: [Comparação estrutural das camadas entre Linux (GNU/systemd) e macOS (Darwin/XNU).],
)

O XNU reúne três subsistemas principais dentro do mesmo espaço de endereço do kernel para evitar a penalidade de troca de contexto de microkernels puros:

- *Mach:* Responsável por primitivas de baixo nível, escalonamento de threads, memória virtual, comunicação interprocessos (Mach ports) e abstração de CPU.
- *BSD:* Fornece a camada POSIX, tabela de processos, permissões UNIX (UID/GID), pilha de rede (`socket`), VFS e chamadas de sistema padrão.
- *I/O Kit:* Framework orientado a objetos (C++ restrito) para drivers de hardware, gerenciamento de energia e árvore de dispositivos (consultável via `ioreg`).

#compare-table(
  columns: (0.9fr, 1.05fr, 1.05fr),
  headers: ([Subsistema], [Linux], [macOS (Darwin/XNU)]),
  [Arquitetura do Kernel], [Monolítico modular (`.ko`)], [Híbrido (Mach + BSD + I/O Kit)],
  [Camada C padrão / ABI], [`glibc` / `musl` (syscall direta estável)], [`libSystem.dylib` (ABI estável via `libSystem`, não syscalls)],
  [Módulos de kernel], [LKM (`modprobe`, `lsmod`)], [System Extensions / DriverKit (userspace); `.kext` em depreciação],
  [Controle de acesso obrigatório], [LSM (SELinux / AppArmor)], [MAC Framework + SIP + TCC + Sandbox],
  [Árvore de dispositivos], [`sysfs` (`/sys/devices`), `udev`], [I/O Kit Registry (`ioreg`), `system_profiler`],
)

#callout("divergencia", title: "Estabilidade de ABI: Syscalls diretas vs. libSystem")[
  No Linux, a interface de syscalls do kernel é uma ABI estável garantida indefinidamente (o que permite binários estáticos Go/Rust invocando `syscall` diretamente). No macOS, *syscalls brutas não são ABI estável* e podem mudar entre versões do sistema: todo binário deve vincular-se dinamicamente a `/usr/lib/libSystem.B.dylib`.
]

== Userland BSD vs. GNU

Ferramentas centrais do cotidiano (`sed`, `tar`, `find`, `date`, `stat`, `ps`, `xargs`) derivam do FreeBSD/NetBSD e não do projeto GNU `coreutils`. Muitas flags longas (`--color`, `--recursive`) ou comportamentos implícitos do GNU não existem por padrão ou exigem sintaxe distinta. O catálogo completo dessas armadilhas e suas estratégias de mitigação são tratados no @cap-terminal.

== Modelo de Segurança em Camadas

No Linux tradicional, `root` (UID 0) detém controle quase absoluto sobre o sistema de arquivos e processos (salvo políticas explícitas de SELinux/AppArmor ou containers sem privilégios). No macOS moderno, `sudo` não garante acesso irrestrito devido a quatro barreiras independentes.

=== SIP (System Integrity Protection)

Introduzido no OS X El Capitan e reforçado pelo *Signed System Volume (SSV)* no macOS Big Sur+, o SIP protege o sistema operacional contra alterações mesmo por processos com UID 0.

#callout("seguranca", title: "Root não significa acesso irrestrito")[
  Mesmo com `sudo`, o SIP bloqueia escrita em `/System`, `/usr` (exceto `/usr/local`), `/bin`, `/sbin` e aplicativos nativos em `/Applications`. Além disso, o carregador dinâmico (`dyld`) remove variáveis `DYLD_LIBRARY_PATH` e `DYLD_INSERT_LIBRARIES` ao executar binários protegidos do sistema.
]

Para verificar o estado do SIP e inspecionar flags de proteção em arquivos/diretórios:

```bash
# Verificar se o SIP está ativo (esperado: enabled)
csrutil status

# Verificar a flag 'restricted' (SIP) em diretórios do sistema
ls -ldO /System /usr/bin /usr/local
```

=== TCC (Transparency, Consent, and Control)

O *TCC* é o subsistema de privacidade do macOS. Ele controla o acesso de aplicativos e binários a dados sensíveis do usuário (`~/Desktop`, `~/Documents`, `~/Downloads`, Mail, Safari) e recursos de hardware (câmera, microfone, gravação de tela, automação via AppleEvents).

Quando um script executado via `launchd`, `cron` ou sessão SSH falha inesperadamente com `Operation not permitted` ao tentar ler `~/Documents`, a causa quase sempre é um bloqueio do TCC — não permissões `chmod`/`chown`. A autorização é concedida ao aplicativo pai responsável pelo processo (por exemplo, o emulador de terminal ou `/usr/sbin/sshd`) em *Ajustes do Sistema → Privacidade e Segurança → Acesso Total ao Disco (Full Disk Access)*.

```bash
# Resetar permissões TCC de um bundle específico (útil em debugging)
tccutil reset All com.mitchellh.ghostty
```

=== Gatekeeper, Notarization e Quarentena

Binários baixados via navegador ou clientes HTTP gráficos recebem o atributo estendido `com.apple.quarantine`. Na primeira execução, o Gatekeeper verifica se o aplicativo foi assinado por um desenvolvedor identificado e notarizado pela Apple.

Para ferramentas CLI ou builds internos confiáveis bloqueados pelo aviso de desenvolvedor não identificado:

```bash
# Inspecionar atributos estendidos de quarentena
xattr -l ~/Downloads/ferramenta-cli

# Remover quarentena recursivamente apenas em artefatos confiáveis
xattr -dr com.apple.quarantine /Applications/MeuApp.app

# Avaliar política do Gatekeeper sobre um binário ou app
spctl --assess --verbose=4 /Applications/MeuApp.app
```

=== Code Signing Obrigatório em Apple Silicon

#callout("silicon", title: "Assinatura ad-hoc em binários ARM64")[
  No macOS em Apple Silicon (`arm64`), o kernel exige assinatura de código válida para mapear páginas executáveis na memória. Binários compilados manualmente ou modificados pós-linkagem (ex.: após `install_name_tool` ou strip customizado) sem assinatura recebem `SIGKILL` (`Killed: 9`) imediato por `Code Signature Invalid`.
]

```bash
# Inspecionar assinatura e entitlements de um executável
codesign -dv --verbose=4 ./meu-binario
codesign -d --entitlements - ./meu-binario

# Aplicar assinatura ad-hoc local para habilitar execução em ARM64
codesign -s - --force ./meu-binario
```

== Binários Mach-O vs. ELF

O macOS utiliza o formato *Mach-O* em vez de ELF, com suporte nativo a *Universal Binaries* (arquivos que encapsulam código `arm64` e `x86_64` em um único executável). Em vez de `RPATH`/`RUNPATH` do ELF, bibliotecas compartilhadas (`.dylib`) usam _install names_ baseados em `@rpath`, `@loader_path` e `@executable_path`.

#compare-table(
  columns: (0.95fr, 1.0fr, 1.05fr),
  headers: ([Tarefa de Inspeção / Linkagem], [Linux (ELF)], [macOS (Mach-O)]),
  [Listar bibliotecas dinâmicas], [`ldd ./binario`], [`otool -L ./binario`],
  [Inspecionar cabeçalhos / seções], [`readelf -h -S ./binario`], [`otool -hv ./binario`],
  [Tabela de símbolos], [`nm -D ./binario`], [`nm -gU ./binario`],
  [Alterar caminho de `.dylib` / rpath], [`patchelf --set-rpath`], [`install_name_tool -change` / `-add_rpath`],
  [Verificar arquiteturas embutidas], [`file ./binario`], [`lipo -info ./binario` / `file ./binario`],
)

== APFS vs. ext4 / Btrfs / XFS

O *Apple File System (APFS)* substituiu o HFS+ e opera com um modelo de *Container* único que agrupa múltiplos volumes lógicos compartilhando o mesmo pool de espaço livre — dispensando redimensionamento de partições como ocorre em `ext4` ou `XFS` sem LVM.

#figure(
  image("/assets/apfs-container.svg", width: 100%),
  caption: [Partições fixas no Linux vs. pool dinâmico de volumes em um Container APFS.],
)

#compare-table(
  columns: (0.9fr, 1.05fr, 1.05fr),
  headers: ([Característica], [Linux (ext4 / Btrfs / XFS)], [macOS (APFS)]),
  [Clones instantâneos (CoW)], [`cp --reflink=auto` (Btrfs/XFS)], [`cp -c` (nativo e instantâneo em APFS)],
  [Case-sensitivity padrão], [*Case-sensitive* por padrão], [*Case-insensitive, case-preserving* por padrão],
  [Snapshots locais], [LVM / Btrfs snapshots], [`tmutil localsnapshot` / `tmutil listlocalsnapshots /`],
  [Espaço livre reportado], [`df -h` reflete uso direto], [`df -h` ignora *Purgeable Space* exibido no Finder],
  [Estrutura raiz do sistema], [`/` único (ou partições)], [SSV read-only (`Macintosh HD`) + `Data` via _Firmlinks_],
)

=== Riscos de Case-Insensitivity e Volume APFS Case-Sensitive

O padrão *case-insensitive* do APFS causa colisões silenciosas ao clonar repositórios Linux que contêm arquivos diferenciados apenas por maiúsculas/minúsculas (ex.: `Makefile` e `makefile`, ou pacotes Go/Python) ou ao montar volumes em containers Docker/OrbStack.

A solução recomendada para engenharia sem formatar a máquina é adicionar um volume *APFSX (Case-Sensitive)* dedicado dentro do próprio container APFS raiz e montá-lo em `~/Developer`.

#code-snippet("snippets/create-case-sensitive-volume.sh", lang: "bash", title: "Criação segura de volume APFS Case-Sensitive: snippets/create-case-sensitive-volume.sh")
