#import "../template/components.typ": compare-table

= Playbook de Troubleshooting (Top 15 Erros na Migração) <apendice-c>

Guia de resposta rápida para os 15 incidentes mais frequentes ao migrar fluxos Linux para o macOS Apple Silicon.

#compare-table(
  columns: (0.85fr, 0.95fr, 1.2fr),
  headers: ([Sintoma Observado], [Causa Raiz], [Diagnóstico e Solução Imediata]),
  [`Operation not permitted` em script ou cron], [Bloqueio de privacidade do *TCC* (não é `chmod`)], [Conceder *Full Disk Access* ao terminal ou binário executor em Ajustes → Privacidade],
  [`Killed: 9` imediato em binário local], [Falta de assinatura de código ARM64 (`Code Signature Invalid`)], [Assinar localmente: `codesign -s - --force ./binario`],
  [`sed: invalid command code`], [`sed -i` BSD exige argumento de extensão de backup], [Usar `sed -i '' 's/a/b/g' arquivo` ou instalar `gnu-sed` (`gsed`)],
  [Arquivos `._*` dentro de `.tar.gz`], [`bsdtar` inclui AppleDouble e atributos estendidos], [Exportar `COPYFILE_DISABLE=1` antes de executar `tar`],
  [Colisão de arquivos no `git clone`], [APFS padrão é _case-insensitive_], [Clonar em volume APFSX Case-Sensitive dedicado (`~/Developer`)],
  [`DYLD_LIBRARY_PATH` ignorado], [SIP remove variáveis `DYLD_*` em binários protegidos], [Usar `@rpath` via `install_name_tool` ou binários fora de `/usr/bin`],
  [VPN resolve no browser, falha no `dig`], [`/etc/resolv.conf` não reflete o `mDNSResponder`], [Inspecionar com `scutil --dns` e configurar `/etc/resolver/<domínio>`],
  [`127.0.0.2` retorna `Can't assign requested address`], [Apenas `127.0.0.1` vem ativo em `lo0` por padrão], [Criar alias: `sudo ifconfig lo0 alias 127.0.0.2 up`],
  [Job `launchd` falha com exit code `78`], [`PATH` mínimo no `launchd` ou `WorkingDirectory` ausente], [Definir `EnvironmentVariables` → `PATH` e validar XML com `plutil -lint`],
  [`gcc` compila com flags de Clang], [`/usr/bin/gcc` é um shim para o Apple Clang], [Instalar GCC real via `brew install gcc` e invocar `gcc-14`],
  [`declare -A: invalid option` no Bash], [`/bin/bash` do macOS está congelado na versão 3.2], [Instalar `brew install bash` e usar `#!/usr/bin/env bash`],
  [`df -h` mostra menos espaço que o Finder], [`df` ignora *Purgeable Space* e snapshots locais APFS], [Inspecionar snapshots com `tmutil listlocalsnapshots /`],
  [`cp -R dir/ dest/` não cria subpasta `dir`], [Barra final em `dir/` no BSD copia apenas o conteúdo], [Omitir a barra final na origem: `cp -R dir dest/`],
  [App baixado bloqueado pelo Gatekeeper], [Atributo `com.apple.quarantine` ativo], [Remover em artefato confiável: `xattr -dr com.apple.quarantine App.app`],
  [Build lento em bind mount / erro `amd64`], [Overhead APFS ↔ VirtioFS ou emulação QEMU sem Rosetta], [Isolar `node_modules`/`target` em volume nomeado e ativar `--vz-rosetta`],
)
