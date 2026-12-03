#import "../template/components.typ": callout, chapter-intro, compare-table

= Containers, Virtualização e Arquitetura ARM64 <cap-containers>

#chapter-intro(
  [Dominar o ecossistema de containers Linux e máquinas virtuais no macOS Apple Silicon, maximizando performance de I/O e confiabilidade de builds multi-arquitetura.],
  [
    - Por que containers Linux exigem micro-VM (`Virtualization.framework` / `vz`)
    - Matriz comparativa: Docker Desktop vs. OrbStack vs. Colima (Lima) vs. Podman
    - Performance de volumes (VirtioFS) e mitigação em monorepos pesados
    - Builds multi-arch (`docker buildx`) e emulação `linux/amd64` via Rosetta 2
    - VMs Linux locais para testes reais (`Lima`, `UTM`, `Tart`)
  ],
)

== Arquitetura de Containers no macOS

No Linux, containers são processos nativos do host isolados por `namespaces` e limitados por `cgroups`. Como o kernel XNU do macOS não implementa essas primitivas Linux, todo runtime de containers no macOS executa uma *micro-VM Linux* leve sobre o `Virtualization.framework` (`vz`) e o `Hypervisor.framework` da Apple.

#figure(
  image("/assets/containers-vm-arch.svg", width: 100%),
  caption: [Execução nativa de containers no Linux vs. micro-VM Linux via `Virtualization.framework` no macOS.],
)

== Matriz Comparativa de Runtimes

#compare-table(
  columns: (0.85fr, 0.75fr, 0.75fr, 0.75fr, 0.75fr),
  headers: ([Critério], [Docker Desktop], [OrbStack], [Colima (Lima)], [Podman]),
  [Licenciamento], [Pago p/ empresas (>250 func. ou >US\$ 10M)], [Pago p/ uso comercial; gratuito pessoal], [100% Open Source (MIT)], [100% Open Source (Apache 2.0)],
  [Consumo de RAM/Bateria], [Moderado a alto (VM fixa)], [Muito baixo (memória elástica)], [Baixo e configurável via flags], [Baixo (máquina Podman dedicada)],
  [I/O de Volumes], [VirtioFS], [VirtioFS altamente otimizado], [VirtioFS (`--vm-type=vz`)], [VirtioFS (`applehv`)],
  [Rede / DNS de Containers], [Port-forward padrão], [Domínios `*.orb.local` diretos sem port-forward], [Port-forward padrão / IP VM], [Port-forward / rootless],
  [Emulação `linux/amd64`], [Rosetta 2 ou QEMU], [Rosetta 2 nativo], [Rosetta 2 (`--vz-rosetta`)], [QEMU / Rosetta (`applehv`)],
  [Kubernetes embutido], [Sim (1 clique)], [Sim (leve e rápido)], [Sim (`--kubernetes` / k3s)], [Via `kind` ou Podman Pods],
)

#callout("dica", title: "Configuração recomendada de Colima em Apple Silicon")[
  Se você precisa de uma stack 100% open source sem licenciamento comercial, inicialize o Colima usando o hypervisor nativo `vz`, VirtioFS e Rosetta 2:
  `colima start --cpu 4 --memory 8 --vm-type=vz --mount-type=virtiofs --vz-rosetta`
]

== Performance de I/O em Volumes (VirtioFS)

Em Linux, um _bind mount_ (`-v $PWD:/app`) acessa o VFS diretamente sem overhead. No macOS, cada leitura/escrita atravessa a fronteira APFS ↔ VirtioFS ↔ Guest Linux, degradando cargas com dezenas de milhares de arquivos pequenos (`node_modules/`, `target/` do Rust, `vendor/`).

*Padrões de mitigação:*
1. *Volumes nomeados para dependências pesadas:* Monte o código-fonte via bind mount, mas isole `node_modules` ou caches de build em um volume Docker nomeado dentro da VM (`-v app_node_modules:/app/node_modules`).
2. *Cache de compilação dentro da VM:* Mantenha `CARGO_TARGET_DIR` ou caches Gradle/Maven em volumes Linux nativos da VM.
3. *Atenção ao case-sensitivity:* Como o APFS padrão é _case-insensitive_, prefira manter repositórios sensíveis a maiúsculas no volume APFSX (`~/Developer`) criado no Capítulo 1.

== Builds Multi-Arch e Rosetta 2 (`linux/amd64` vs. `linux/arm64`)

#callout("silicon", title: "Imagens amd64 no Apple Silicon: Rosetta 2 vs. QEMU")[
  Executar imagens `linux/amd64` via QEMU em user-mode é lento e pode falhar em instruções AVX/JIT (JVM, .NET, bancos de dados). Habilitar *Rosetta 2 dentro da VM Linux* (via `binfmt_misc` no `Virtualization.framework`) reduz drasticamente a penalidade de tradução binária x86_64 → ARM64.
]

Para builds de produção destinados a servidores x86_64 a partir do Mac ARM64:

```bash
# Construir e publicar imagem multi-arquitetura usando buildx
docker buildx build \
  --platform linux/amd64,linux/arm64 \
  -t ghcr.io/org/app:latest \
  --push .
```

Evite fixar `export DOCKER_DEFAULT_PLATFORM=linux/amd64` permanentemente no seu shell, pois isso força emulação mesmo quando há imagens `arm64` nativas disponíveis; prefira passar `--platform linux/amd64` apenas nos casos pontuais que exigem x86_64.

== VMs Linux Locais para Testes Reais

Quando precisar validar comportamento real de kernel Linux, `systemd`, `iptables`/`nftables` ou eBPF fora de containers:

- *Lima (`limactl`):* Cria VMs Ubuntu/Debian/Fedora headless integradas ao seu terminal em segundos com compartilhamento de arquivos e encaminhamento automático de portas.
- *UTM:* Interface gráfica baseada em QEMU e Apple Virtualization para desktops Linux ou arquiteturas emuladas.
- *Tart:* Focado em CI/CD local para subir VMs macOS e Linux reproduzíveis via imagens OCI.
