#import "../template/components.typ": callout, chapter-intro, compare-table

= Processos, Memória Unificada, Observabilidade e Debugging <cap-processos>

#chapter-intro(
  [Substituir o conjunto clássico de ferramentas de inspeção de processos, memória e tracing do Linux (`ps`, `free`, `strace`, `perf`, `gdb`) pelos equivalentes nativos do macOS em Apple Silicon.],
  [
    - Controle de processos (`ps`, `pgrep`, `pkill`, `killall`, `lsof`)
    - Monitoramento e telemetria Apple Silicon (`top`, `htop`, `btop`, `powermetrics`, `macmon`)
    - Gestão de memória: _Memory Pressure_, _Compressed Memory_, swap e Memória Unificada (UMA)
    - Tracing e debugging (`fs_usage`, `dtruss`, `sample`, `spindump`, `xctrace`, `lldb`)
  ],
)

== Inspeção e Controle de Processos

Os comandos `ps`, `pgrep`, `pkill` e `kill` existem no macOS com semântica muito próxima à do Linux, porém suas flags refletem a herança BSD.

- *`ps aux` e `ps -ef`:* Ambos funcionam, mas flags GNU como `ps aux --sort=-%mem` não existem no BSD. Ordene pela saída de CPU ou memória com `ps aux -r` (CPU) ou `ps aux -m` (memória).
- *`killall`:* Tanto no Linux (`psmisc`) quanto no macOS/FreeBSD, `killall <nome>` encerra processos pelo nome (o comportamento destrutivo de encerrar _todos_ os processos do sistema é restrito a sistemas SysV/Solaris). Ainda assim, há diferenças de flags: no Linux `-r` ativa regex e `-I` ignora maiúsculas; no macOS/BSD `-m` ativa regex e a correspondência é _case-sensitive_ por padrão.
- *`lsof` no lugar de `ss` / `fuser`:* Como não há `ss` nem `netstat -p` com o mesmo nível de detalhe do `/proc/<pid>/fd`, o `lsof` é a ferramenta universal no macOS.

```bash
# Portas TCP em escuta com PID e processo (substitui ss -tulpn)
lsof -iTCP -sTCP:LISTEN -nP

# Arquivos e sockets abertos por um PID específico
lsof -p <PID>

# Descobrir qual processo está travando um ponto de montagem ou diretório
lsof +D /Volumes/MeuDisco
```

== Monitoramento e Telemetria Apple Silicon

O macOS oferece ferramentas gráficas (`Activity Monitor`) e CLI para diagnóstico rápido:

- *`top` (flags BSD):* Diferente do `top` procps-ng do Linux, ordene por CPU com `top -o cpu` ou por memória residente com `top -o mem -n 20`. Para uso interativo moderno, instale `htop` ou `btop` via Homebrew.
- *`iostat` e `vm_stat`:* `iostat -d 2` exibe taxa de leitura/escrita em disco; `vm_stat 2` reporta falhas de página, compressões e swap em páginas de 16 KB (Apple Silicon).
- *Telemetria de CPU P/E-cores, GPU e ANE:* O utilitário nativo `powermetrics` mede frequência de núcleos de Performance/Eficiência, consumo em Watts e uso de GPU/Neural Engine (requer `sudo`). Para monitorar sem `root` no dia a dia, instale `macmon` (`brew install macmon`).

```bash
# Amostra única de consumo de CPU, GPU e energia sem loop infinito
sudo powermetrics --samplers cpu_power,gpu_power -n 1 -i 1000
```

== Gestão de Memória e Memória Unificada (UMA)

Em máquinas x86_64 tradicionais com GPU dedicada, CPU e GPU mantêm barramentos e pools separados (RAM vs. VRAM), exigindo cópias explícitas via PCIe. Em *Apple Silicon*, CPU, GPU e Neural Engine (ANE) compartilham um único pool físico de *Memória Unificada (UMA)* de alta largura de banda e baixa latência.

#figure(
  image("/assets/uma-memory.svg", width: 100%),
  caption: [Memória discreta tradicional vs. Arquitetura de Memória Unificada (UMA) no Apple Silicon.],
)

#callout("silicon", title: "Por que 'memória livre' baixa não indica problema")[
  Assim como o Linux usa RAM ociosa para page cache, o macOS mantém páginas inativas e cache de arquivos alocados. O indicador confiável não é a memória livre, mas a *Memory Pressure* (consultável via `memory_pressure`):
  - *Verde:* Memória folgada, sem gargalo.
  - *Amarela:* O kernel está comprimindo páginas inativas em RAM (*Compressed Memory*).
  - *Vermelha:* RAM e compressão saturadas; paginação intensa para o SSD NVMe. Diferente do *OOM Killer* agressivo do Linux, o macOS evita matar processos silenciosamente e recorre primeiro a swap dinâmico no SSD (até o limite do espaço em disco, quando exibe aviso ao usuário).
]

Na prática, a UMA beneficia diretamente cargas de engenharia: compilações paralelas intensas (`cargo`, `ninja`, `go`), múltiplas micro-VMs de containers e execução local de *LLMs* acelerados via Metal/ANE (que conseguem alocar dezenas de gigabytes diretamente sem limite artificial de VRAM).

== Tracing, Profiling e Debugging (Onde está o `strace`?)

O Darwin não possui `strace` nem `perf` nativos, mas oferece ferramentas equivalentes — algumas sujeitas às restrições do SIP.

#compare-table(
  columns: (0.9fr, 1.0fr, 1.1fr),
  headers: ([Objetivo], [Linux], [macOS]),
  [Rastrear I/O de arquivos em tempo real], [`strace -e trace=file <cmd>`], [`sudo fs_usage -w -f filesys <nome_ou_pid>`],
  [Rastrear syscalls de um processo], [`strace -f -p <pid>`], [`sudo dtruss -p <pid>` (requer SIP parcial se binário protegido)],
  [Sampling rápido de callstack (CLI)], [`perf record -g`], [`sample <pid> 5 -file /tmp/sample.txt`],
  [Diagnóstico de app travado (hang)], [`pstack` / `gdb`], [`spindump <pid>` / `xcrun xctrace`],
  [Debugger interativo], [`gdb ./binario`], [`lldb ./binario`],
)

#callout("seguranca", title: "Restrições do SIP sobre dtruss e dtrace")[
  O utilitário `dtruss` (wrapper de `dtrace`) é bloqueado pelo SIP ao tentar anexar em binários nativos do sistema (`/bin`, `/usr/bin`). Para binários próprios ou instalados via Homebrew sem restrição de `hardened runtime`, `fs_usage` e `lldb` funcionam com o SIP totalmente ativado; se precisar de `dtrace` completo em binários do sistema, o macOS exige desabilitar apenas a proteção DTrace via Recovery Mode (`csrutil enable --without dtrace`).
]

=== Guia Rápido `gdb` → `lldb`

#compare-table(
  columns: (0.9fr, 1.05fr, 1.05fr),
  headers: ([Ação no Debugger], [GDB (Linux)], [LLDB (macOS)]),
  [Executar com argumentos], [`run arg1 arg2`], [`process launch -- arg1 arg2` (ou `r arg1 arg2`)],
  [Definir breakpoint], [`break main` / `b file.c:42`], [`breakpoint set -n main` / `b file.c:42`],
  [Inspecionar backtrace], [`bt` / `bt full`], [`thread backtrace` (`bt`) / `frame variable`],
  [Anexar a PID em execução], [`gdb -p <pid>`], [`lldb -p <pid>`],
)
