#import "../template/components.typ": callout, chapter-intro, code-snippet, compare-table

= Automação do Sistema, Rede, Credenciais e Ergonomia <cap-automacao-rede>

#chapter-intro(
  [Viabilizar Infrastructure-as-Code da estação de trabalho com `defaults`, diagnosticar rede e DNS sem armadilhas, configurar firewall/SSH/Touch ID e adaptar atalhos e janelas.],
  [
    - Sistema de Preferências (`defaults`) e descoberta de chaves ocultas
    - Rede e DNS: `scutil --dns`, `mDNSResponder`, split-DNS em `/etc/resolver/` e `lo0`
    - Firewall (`pf`/`pfctl`), SSH Keychain, GPG e Touch ID persistente (`/etc/pam.d/sudo_local`)
    - Ergonomia: `Command` vs. `Control`, `hidutil` e Tiling Window Managers (AeroSpace vs. Yabai)
  ],
)

== Sistema de Preferências (`defaults`)

Quase toda configuração gráfica do macOS é armazenada em arquivos `.plist` gerenciáveis via CLI pelo comando `defaults` — equivalente prático a `gsettings`/`dconf` no GNOME.

```bash
# Ler todas as chaves de um domínio (ex: Finder ou NSGlobalDomain / -g)
defaults read com.apple.finder

# Escrever configurações comuns de desenvolvimento
defaults write -g ApplePressAndHoldEnabled -bool false
defaults write com.apple.finder AppleShowAllExtensions -bool true
defaults write com.apple.dock autohide -bool true

# Aplicar mudanças reiniciando o processo responsável
killall Finder Dock SystemUIServer
```

Para descobrir qual chave uma opção da interface altera: capture `defaults read > /tmp/antes.txt`, altere a opção nos Ajustes do Sistema, capture `defaults read > /tmp/depois.txt` e compare com `diff -u /tmp/antes.txt /tmp/depois.txt`.

== Rede, Interfaces e Pegadinhas de DNS

#compare-table(
  columns: (0.85fr, 1.0fr, 1.15fr),
  headers: ([Objetivo], [Linux (`iproute2` / `nmcli`)], [macOS]),
  [Listar interfaces e IPs], [`ip -br a`], [`ifconfig` / `ipconfig getifaddr en0`],
  [Tabela de rotas / rota para host], [`ip route` / `ip route get 1.1.1.1`], [`netstat -rn` / `route -n get 1.1.1.1`],
  [Portas TCP/UDP abertas], [`ss -tulpn`], [`lsof -iTCP -sTCP:LISTEN -nP`],
  [Configurar Wi-Fi / DNS / Proxy], [`nmcli`], [`networksetup -listallnetworkservices`],
  [Inspecionar resolvedor DNS ativo], [`resolvectl status`], [`scutil --dns`],
)

#callout("divergencia", title: "/etc/resolv.conf é ignorado pela maioria das aplicações")[
  Embora o macOS gere `/etc/resolv.conf` para ferramentas legadas (`dig`, `nslookup` em certos cenários), aplicações nativas, navegadores, `curl` e `git` resolvem nomes através do daemon `mDNSResponder`. Sempre diagnostique DNS e VPNs com `scutil --dns`.
]

=== Flush de DNS, Split-DNS Nativo e Loopback `lo0`

- *Limpar cache DNS:* `sudo dscacheutil -flushcache && sudo killall -HUP mDNSResponder`.
- *Split-DNS nativo (`/etc/resolver/`):* Para rotear domínios internos (ex.: `*.corp.internal`) para um servidor DNS específico da VPN ou cluster local sem alterar o DNS global, crie `/etc/resolver/corp.internal` contendo `nameserver 10.10.0.2`.
- *Aliases no Loopback `lo0`:* Diferente do Linux, onde toda a sub-rede `127.0.0.0/8` responde imediatamente, no macOS apenas `127.0.0.1` está ativo por padrão. Para rodar serviços locais em `127.0.0.2`, crie o alias com `sudo ifconfig lo0 alias 127.0.0.2 up`.

== Firewall, SSH Keychain e Touch ID

=== Packet Filter (`pf`) vs. `iptables` / `nftables`

O macOS utiliza o *Packet Filter (`pf`)* herdado do OpenBSD (controlado via `pfctl`) em conjunto com o *Application Firewall* (`/usr/libexec/ApplicationFirewall/socketfilterfw`).

#code-snippet("snippets/pf-dev.conf", lang: "text", title: "Âncora de firewall para portas locais: snippets/pf-dev.conf")

=== SSH, Keychain, GPG e Touch ID Persistente

Configure `~/.ssh/config` com `AddKeysToAgent yes` e `UseKeychain yes` para que senhas de chaves Ed25519 fiquem armazenadas no Keychain do macOS (`ssh-add --apple-use-keychain ~/.ssh/id_ed25519`). Para assinaturas Git via GPG, instale `pinentry-mac` (`brew install pinentry-mac`).

#callout("dica", title: "Touch ID persistente no sudo (/etc/pam.d/sudo_local)")[
  Evite editar `/etc/pam.d/sudo` diretamente, pois atualizações do macOS sobrescrevem esse arquivo. Desde o macOS Sonoma+, crie `/etc/pam.d/sudo_local` com `auth sufficient pam_tid.so` (ou ative `security.pam.services.sudo_local.touchIdAuth = true` no `nix-darwin`): o arquivo sobrevive a atualizações do sistema.
]

== Ergonomia, Teclado e Tiling Window Managers

=== `Command` vs. `Control` e Atalhos Emacs Nativos

O macOS separa atalhos de edição/sistema (`Command`: `Cmd+C`, `Cmd+V`, `Cmd+T`) dos sinais de controle do terminal (`Control`: `Ctrl+C`, `Ctrl+D`, `Ctrl+R`), eliminando o conflito clássico `Ctrl+C` vs. `Ctrl+Shift+C` do Linux. Além disso, caixas de texto nativas do macOS suportam atalhos estilo Emacs (`Ctrl+A`, `Ctrl+E`, `Ctrl+K`, `Ctrl+W`) globalmente. Para teclados ABNT2 ou US-International, verifique o layout _ABC - Extended_ ou _Brazilian - ABNT2_ caso encontre divergência em crase/til.

=== Remapeamento com `hidutil` (Zero Dependências)

Sem precisar instalar drivers de terceiros para trocas simples de modificadoras, um LaunchAgent (como visto em @cap-launchd) executando `hidutil` remapeia `Caps Lock` para `Left Control` nativamente no login:

#code-snippet("snippets/com.user.hidutil-capslock.plist", lang: "xml", title: "Remap Caps Lock -> Control via hidutil: snippets/com.user.hidutil-capslock.plist")

Para remapeamentos avançados por aplicativo ou camadas (_tap-hold_ Caps Lock = Esc/Ctrl), utilize *Karabiner-Elements*.

=== Tiling Window Managers: AeroSpace vs. Yabai

Migrantes de *i3* ou *Sway* têm duas opções principais no macOS:

- *AeroSpace:* Emula workspaces virtuais e tiling em árvore sem exigir desabilitação do SIP e sem injeção de código no Dock.
- *Yabai:* Oferece tiling avançado, bordas e controle de janelas nativas, mas recursos como movimentação instantânea de Spaces exigem desabilitar parcialmente o SIP.

#code-snippet("snippets/aerospace.toml", lang: "toml", title: "Configuração i3-like sem desabilitar SIP: snippets/aerospace.toml")
