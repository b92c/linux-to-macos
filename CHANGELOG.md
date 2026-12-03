# Changelog

## v1.0.0 — Release Inicial (2026-12-03)

Primeira versão estável do guia **Linux para macOS: Guia Definitivo de Engenharia, Arquitetura e Operações**, validado para **macOS 15+ (Sequoia) / Apple Silicon (ARM64)**.

### Conteúdo Editorial (Capítulos 1–8 e Apêndices A–C)
- **Capítulo 1:** Kernel XNU (Mach + BSD + I/O Kit), `libSystem` vs. `glibc`, SIP, TCC/Full Disk Access, Gatekeeper, Code Signing obrigatório em ARM64 (`codesign -s -`), Mach-O (`otool`, `install_name_tool`, `lipo`) e APFS (Containers, Firmlinks, `cp -c`, snapshots e criação de volume `APFSX` Case-Sensitive).
- **Capítulo 2:** Mapeamento completo `FHS → macOS`, `/Library` vs. `~/Library` e XDG, Unified Logging (`log show`/`log stream` vs. `journalctl`), substitutos de `/proc` e `/sys`, bundles `.app` e `FSEvents`/`kqueue`/`ulimit -n`.
- **Capítulo 3:** Xcode CLT (Clang vs. GCC), Homebrew (`/opt/homebrew`, Formulae, Casks, `Brewfile`, `mas`), `mise`/`uv`/`rustup` e **seção prática dedicada a `nix-darwin` + Home Manager** com Nix Flakes (modelo híbrido, `system.defaults`, `darwin-rebuild`).
- **Capítulo 4:** `launchd` (PID 1) e domínios (`system`, `gui/<uid>`), `.plist` vs. `.service`, equivalência moderna `systemctl → launchctl` (`bootstrap`/`bootout`/`kickstart`/`print`), timers e checklist de depuração.
- **Capítulo 5:** Controle de processos (`ps`, `killall`, `lsof`), telemetria Apple Silicon (`powermetrics`, `macmon`), Memória Unificada (UMA) e _Memory Pressure_, tracing (`fs_usage`, `dtruss`, `sample`, `xctrace`) e guia `gdb → lldb`.
- **Capítulo 6:** Zsh vs. Bash 3.2 congelado, armadilhas BSD vs. GNU (`sed -i ''`, `cp -R dir/`, `COPYFILE_DISABLE=1`, `xargs`, `find`, `date`, `stat`), estratégias de mitigação, `pbcopy`/`open`/`caffeinate`/`mdfind` e stack de terminal.
- **Capítulo 7:** `defaults`, diagnóstico DNS (`scutil --dns`, `mDNSResponder`, `/etc/resolver/`), `lo0` aliases, `pf`/`pfctl`, SSH Keychain, `pinentry-mac`, Touch ID persistente (`/etc/pam.d/sudo_local`), `hidutil` e AeroSpace vs. Yabai.
- **Capítulo 8:** Micro-VMs via `Virtualization.framework`, matriz Docker Desktop vs. OrbStack vs. Colima vs. Podman, otimização de I/O no VirtioFS, `docker buildx` multi-arch com Rosetta 2 e VMs locais (`Lima`, `UTM`, `Tart`).
- **Apêndices A, B e C:** Cheat Sheet condensado, script de bootstrap idempotente comentado (`snippets/bootstrap.sh`) e Playbook de Troubleshooting (Top 15 erros na migração).

### Pipeline Typst & Qualidade (M1–M4)
- Compilação em **Typst 0.15.1** com ligaduras desativadas (`calt: 0, liga: 0`) e fontes 100% embutidas.
- 4 diagramas vetoriais SVG (`xnu-vs-linux`, `apfs-container`, `launchd-domains`, `uma-memory`, `containers-vm-arch` — 5 diagramas ao todo).
- 9 snippets validados em CI (`shellcheck`, `shfmt`, `plutil -lint`, `tomllib`, `nix-instantiate`).
- Correções de QA visual na v1.0.0: contraste de código inline em cabeçalhos de tabela, numeração `A`/`B`/`C` de apêndices no Sumário, supressão de cabeçalho obsoleto em páginas de abertura, remoção de borda dupla em cards de código, suplemento `Capítulo`/`Apêndice` em referências cruzadas e proteção contra quebra de tabelas curtas.
