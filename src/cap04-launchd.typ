#import "../template/components.typ": callout, chapter-intro, code-compare, code-snippet, compare-table

= Serviços, Daemons e Agendamento (`launchd` vs. `systemd`) <cap-launchd>

#chapter-intro(
  [Capacitar a criação, migração, depuração e operação de serviços em background e tarefas agendadas no macOS substituindo `systemd` e `cron`.],
  [
    - Arquitetura do `launchd` como PID 1 e domínios (`system`, `gui/<uid>`, `user/<uid>`)
    - Mapa completo de diretórios (`LaunchDaemons` vs. `LaunchAgents`)
    - Anatomia comparada: Unit Files (`.service` / `.timer`) vs. `.plist` XML
    - Equivalência moderna `systemctl → launchctl` (`bootstrap`, `bootout`, `kickstart`)
    - Agendamento (`StartInterval`, `StartCalendarInterval`, `WatchPaths`) e depuração
  ],
)

== Arquitetura do `launchd` (PID 1) e Domínios

Assim como o `systemd` é o processo `PID 1` em distribuições Linux modernas, o *`launchd`* é o gerenciador raiz de processos, daemons e sockets do macOS. A diferença central está no modelo de *domínios*: o `launchd` isola serviços de sistema (`system`), agentes da sessão gráfica do usuário (`gui/<uid>`) e agentes de sessão em background (`user/<uid>`).

#figure(
  image("/assets/launchd-domains.svg", width: 100%),
  caption: [Escopos e diretórios do `systemd` comparados aos domínios do `launchd`.],
)

#compare-table(
  columns: (1.15fr, 0.75fr, 1.1fr),
  headers: ([Diretório], [Domínio / Usuário], [Equivalente Linux / Observação]),
  [`/System/Library/LaunchDaemons`], [`system` (`root`)], [Protegido por SIP; daemons nativos da Apple],
  [`/System/Library/LaunchAgents`], [`gui/<uid>`], [Protegido por SIP; agentes nativos da Apple],
  [`/Library/LaunchDaemons`], [`system` (`root`)], [`/etc/systemd/system/` (roda no boot, sem login)],
  [`/Library/LaunchAgents`], [`gui/<uid>`], [Agentes globais aplicados a todo usuário logado],
  [`~/Library/LaunchAgents`], [`gui/<uid>`], [`~/.config/systemd/user/` (agentes do usuário)],
)

== Anatomia Comparada: `systemd` Unit vs. `.plist` XML

No macOS, definições de serviço usam arquivos *Property List (`.plist`)* em XML (em vez de arquivos INI `.service`/`.timer`).

#code-compare(
  ```ini
  [Unit]
  Description=Worker HTTP Local
  After=network.target

  [Service]
  WorkingDirectory=/var/lib/worker
  ExecStart=/usr/bin/python3 -m http.server 8080
  Restart=on-failure
  RestartSec=10

  [Install]
  WantedBy=multi-user.target
  ```,
  ```xml
  <!-- Trecho equivalente em LaunchAgent -->
  <key>Label</key>
  <string>com.example.worker</string>
  <key>WorkingDirectory</key>
  <string>/opt/homebrew/var/worker</string>
  <key>ProgramArguments</key>
  <array>
    <string>/opt/homebrew/bin/python3</string>
    <string>-m</string><string>http.server</string>
    <string>8080</string>
  </array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key>
  <dict><key>SuccessfulExit</key><false/></dict>
  <key>ThrottleInterval</key><integer>10</integer>
  ```,
  lang: "ini",
  linux-title: "Linux (worker.service)",
  macos-title: "macOS (com.example.worker.plist)",
)

#callout("divergencia", title: "launchd não carrega ~/.zshrc nem PATH do Homebrew")[
  Processos iniciados pelo `launchd` recebem um ambiente mínimo (`/usr/bin:/bin:/usr/sbin:/sbin`). Referenciar `python3` ou `node` sem caminho absoluto ou sem declarar `EnvironmentVariables` → `PATH` causará falha imediata (`No such file or directory`). Além disso, nunca use scripts que façam _fork/daemonize_ em segundo plano: o `launchd` exige execução em _foreground_.
]

#code-snippet("snippets/com.example.worker.plist", lang: "xml", title: "Serviço contínuo (equivalente a Restart=on-failure): snippets/com.example.worker.plist")

== Tabela de Equivalência CLI (`systemctl` → `launchctl`)

#compare-table(
  columns: (0.85fr, 1.0fr, 1.15fr),
  headers: ([Ação], [Linux (`systemd`)], [macOS (`launchctl` moderno)]),
  [Registrar e iniciar], [`systemctl --user start foo`], [`launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/foo.plist`],
  [Parar e remover], [`systemctl --user stop foo`], [`launchctl bootout gui/$(id -u)/com.example.foo`],
  [Reiniciar imediatamente], [`systemctl --user restart foo`], [`launchctl kickstart -k gui/$(id -u)/com.example.foo`],
  [Habilitar persistência], [`systemctl --user enable foo`], [`launchctl enable gui/$(id -u)/com.example.foo`],
  [Desabilitar persistência], [`systemctl --user disable foo`], [`launchctl disable gui/$(id -u)/com.example.foo`],
  [Inspecionar estado e logs], [`systemctl --user status foo`], [`launchctl print gui/$(id -u)/com.example.foo`],
  [Enviar sinal específico], [`systemctl kill -s HUP foo`], [`launchctl kill SIGHUP gui/$(id -u)/com.example.foo`],
)

#callout("dica", title: "Depreciação de load e unload")[
  Os subcomandos legados `launchctl load` e `launchctl unload` não respeitam corretamente domínios modernos e podem falhar silenciosamente em sessões SSH. Utilize sempre `bootstrap`, `bootout`, `kickstart` e `print` com `system` ou `gui/$(id -u)`.
]

== Substituição de `cron` e `systemd-timers`

Embora o `cron` ainda exista no macOS por legado POSIX, ele é desencorajado pela Apple e sofre bloqueios frequentes do TCC. O `launchd` unifica execução recorrente e orientada a eventos no mesmo `.plist`:

- *`StartInterval` (segundos):* Equivalente a `OnUnitActiveSec` (ex.: `300` para rodar a cada 5 minutos).
- *`StartCalendarInterval` (calendário):* Equivalente a `OnCalendar` / `cron`. _Diferença vantajosa:_ se o Mac estiver em *sleep* no horário agendado, o `launchd` executa a tarefa pendente assim que o sistema despertar (diferente do `cron` clássico).
- *`WatchPaths` / `QueueDirectories`:* Equivalente a `systemd.path` — dispara o job automaticamente quando um arquivo ou diretório é modificado.

#code-snippet("snippets/com.example.sync.plist", lang: "xml", title: "Agendamento diário com StartCalendarInterval: snippets/com.example.sync.plist")

== Depuração de Serviços `launchd`

Quando um serviço não inicia ou entra em loop de reinicialização (`ThrottleInterval`), siga este checklist na ordem:

1. *Validar XML:* Execute `plutil -lint ~/Library/LaunchAgents/com.example.worker.plist`.
2. *Verificar permissões (daemons system-wide):* Arquivos em `/Library/LaunchDaemons/` *exigem* propriedade `root:wheel` e permissão `644` (`sudo chown root:wheel ... && sudo chmod 644 ...`), caso contrário o `launchd` recusa o carregamento por segurança.
3. *Inspecionar último código de saída:* Rode `launchctl print gui/$(id -u)/com.example.worker` e procure por `last exit code` (o código `78` / `EX_CONFIG` indica erro de configuração, caminho inválido ou falha de `WorkingDirectory`).
4. *Consultar logs:* Redirecione `StandardOutPath` e `StandardErrorPath` para arquivos graváveis e inspecione eventos do daemon via `log show --predicate 'process == "launchd"' --last 10m --style compact`.
5. *Checar TCC:* Se o log acusar `Operation not permitted` ao acessar `~/Documents` ou `~/Desktop`, conceda *Full Disk Access* ao binário executor.
