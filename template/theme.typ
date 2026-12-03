// Paleta de cores (WCAG AA >= 4.5:1) e tokens tipográficos

#let ink = rgb("#111827")
#let muted = rgb("#4B5563")
#let primary = rgb("#0F3D5E")
#let accent = rgb("#0B6E99")
#let border = rgb("#CBD5E1")
#let surface = rgb("#F8FAFC")
#let code-bg = rgb("#F1F5F9")
#let stripe = rgb("#F8FAFC")

// Tokens semânticos dos callouts (contraste AA + legibilidade em P&B)
#let callout-styles = (
  divergencia: (
    label: "[DIVERGÊNCIA CRÍTICA]",
    accent: rgb("#B91C1C"),
    bg: rgb("#FEF2F2"),
    title-fg: rgb("#7F1D1D"),
  ),
  silicon: (
    label: "[APPLE SILICON]",
    accent: rgb("#1D4ED8"),
    bg: rgb("#EFF6FF"),
    title-fg: rgb("#1E3A8A"),
  ),
  seguranca: (
    label: "[SEGURANÇA / SIP / TCC]",
    accent: rgb("#B45309"),
    bg: rgb("#FFFBEB"),
    title-fg: rgb("#78350F"),
  ),
  dica: (
    label: "[DICA DE PRODUTIVIDADE]",
    accent: rgb("#047857"),
    bg: rgb("#ECFDF5"),
    title-fg: rgb("#064E3B"),
  ),
)

// Fontes de corpo e código (com fallback seguro entre macOS e Linux/CI)
#let body-fonts = (
  "Inter",
  "IBM Plex Sans",
  "Helvetica Neue",
  "Liberation Sans",
  "DejaVu Sans",
  "Arial",
)

#let code-fonts = (
  "JetBrains Mono",
  "JetBrainsMonoNL NFM",
  "JetBrainsMonoNL NF",
  "IBM Plex Mono",
  "Menlo",
  "DejaVu Sans Mono",
)

// Métricas de página (A4 com margens generosas)
#let page-margin = (top: 20mm, bottom: 20mm, left: 18mm, right: 18mm)

// Estado compartilhado para evitar borda dupla em cards de código
#let in-code-card = state("in-code-card", false)

// Estado compartilhado para contraste de código inline em cabeçalhos escuros
#let in-dark-header = state("in-dark-header", false)
