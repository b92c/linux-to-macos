#import "../template/components.typ": compare-table

= Cheat Sheet de Bolso (Linux → macOS) <apendice-a>

Referência rápida condensada para consulta imediata durante a operação diária em estações Apple Silicon.

== Arquitetura, Sistema de Arquivos e Segurança

#compare-table(
  columns: (0.8fr, 1.1fr, 1.1fr),
  headers: ([Ação], [Linux (GNU/systemd)], [macOS (BSD/launchd)]),
  [Clone Copy-on-Write], [`cp --reflink=auto a b`], [`cp -c a b`],
  [Bibliotecas dinâmicas], [`ldd ./bin`], [`otool -L ./bin`],
  [Assinar binário local], [(não exigido por padrão)], [`codesign -s - --force ./bin`],
  [Remover quarentena], [(não aplicável)], [`xattr -dr com.apple.quarantine app`],
  [Discos e partições], [`lsblk -f`], [`diskutil list` / `diskutil apfs list`],
  [Info de CPU / RAM], [`lscpu` / `free -h`], [`sysctl hw.ncpu hw.memsize` / `memory_pressure`],
)

== Pacotes, Serviços e Processos

#compare-table(
  columns: (0.8fr, 1.1fr, 1.1fr),
  headers: ([Ação], [Linux (GNU/systemd)], [macOS (BSD/launchd)]),
  [Instalar pacote CLI], [`sudo apt install pkg`], [`brew install pkg`],
  [Instalar app GUI], [`flatpak install app`], [`brew install --cask app`],
  [Iniciar serviço usuário], [`systemctl --user start svc`], [`launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/svc.plist`],
  [Reiniciar serviço], [`systemctl --user restart svc`], [`launchctl kickstart -k gui/$(id -u)/label`],
  [Status de serviço], [`systemctl --user status svc`], [`launchctl print gui/$(id -u)/label`],
  [Logs em tempo real], [`journalctl -f`], [`log stream --level info`],
  [Portas em escuta], [`ss -tulpn`], [`lsof -iTCP -sTCP:LISTEN -nP`],
  [Rastrear I/O de arquivo], [`strace -e trace=file cmd`], [`sudo fs_usage -w -f filesys nome`],
  [Debugger interativo], [`gdb ./bin`], [`lldb ./bin`],
)

== Rede, Shell e Utilitários do Dia a Dia

#compare-table(
  columns: (0.8fr, 1.1fr, 1.1fr),
  headers: ([Ação], [Linux (GNU/systemd)], [macOS (BSD/launchd)]),
  [Interfaces e rotas], [`ip -br a` / `ip route`], [`ifconfig` / `netstat -rn`],
  [Diagnóstico DNS], [`resolvectl status`], [`scutil --dns`],
  [Flush de cache DNS], [`resolvectl flush-caches`], [`sudo dscacheutil -flushcache && sudo killall -HUP mDNSResponder`],
  [Edição in-place (`sed`)], [`sed -i 's/a/b/g' arq`], [`sed -i '' 's/a/b/g' arq`],
  [Tarball sem metadados], [`tar czf a.tgz dir/`], [`COPYFILE_DISABLE=1 tar czf a.tgz dir/`],
  [Data relativa], [`date -d 'yesterday' +%F`], [`date -v-1d +%F`],
  [Clipboard CLI], [`xclip -sel clip` / `wl-copy`], [`pbcopy` / `pbpaste`],
  [Abrir arquivo ou URL], [`xdg-open <alvo>`], [`open <alvo>`],
  [Inibir suspensão], [`systemd-inhibit cmd`], [`caffeinate -dims cmd`],
)
