#import "theme.typ": *
#import "components.typ": callout

// Ativa numeração alfabética (A.1) e suplemento "Apêndice"
#let appendices(body) = {
  counter(heading).update(0)
  set heading(numbering: "A.1", supplement: [Apêndice])
  body
}

#let book(
  title: "Linux para macOS",
  subtitle: "Guia Definitivo de Engenharia, Arquitetura e Operações",
  author: "Projeto linux-to-macos",
  version: "v0.1.0",
  target-os: "macOS 15+ (Sequoia) / Apple Silicon (ARM64)",
  body,
) = {
  set document(
    title: title,
    author: author,
    date: auto,
    keywords: (
      "Linux",
      "macOS",
      "Darwin",
      "BSD",
      "Apple Silicon",
      "DevOps",
      "Engenharia",
      "launchd",
      "Homebrew",
      "nix-darwin",
    ),
  )

  set text(
    font: body-fonts,
    size: 10pt,
    fill: ink,
    lang: "pt",
    region: "BR",
  )

  set par(
    leading: 0.72em,
    spacing: 0.95em,
    justify: false,
  )

  // Ligaduras desativadas (calt: 0, liga: 0) para garantir copy-paste 100% fiel
  show raw: set text(
    font: code-fonts,
    size: 8.5pt,
    features: (calt: 0, liga: 0),
    hyphenate: false,
  )

  show raw.where(block: false): it => context {
    if in-dark-header.get() {
      highlight(
        fill: primary.lighten(22%),
        radius: 2pt,
        extent: 1.5pt,
        text(fill: white, it),
      )
    } else {
      highlight(
        fill: code-bg,
        radius: 2pt,
        extent: 1.5pt,
        it,
      )
    }
  }

  show raw.where(block: true): it => context {
    if in-code-card.get() {
      it
    } else {
      block(
        width: 100%,
        fill: code-bg,
        stroke: 0.5pt + border,
        radius: 4pt,
        inset: (x: 9pt, y: 8pt),
        it,
      )
    }
  }

  // Links externos destacados sem poluir o Sumário
  show link: it => {
    if type(it.dest) == str {
      set text(fill: accent)
      underline(stroke: 0.4pt + accent.lighten(40%), offset: 1.5pt, it)
    } else {
      it
    }
  }

  // Numeração de capítulos (1.1) e referências cruzadas ("Capítulo 6")
  set heading(numbering: "1.1", supplement: [Capítulo])

  // Prevenção de títulos órfãos
  show heading: set block(sticky: true)

  show heading.where(level: 1): it => {
    pagebreak(weak: true)
    v(4pt)
    let label-prefix = if it.supplement == [Apêndice] { "APÊNDICE" } else { "CAPÍTULO" }
    let num-str = if it.numbering != none {
      context counter(heading).display(it.numbering)
    } else {
      ""
    }
    if num-str != "" {
      text(size: 8.5pt, weight: "bold", fill: accent, tracking: 0.08em)[#label-prefix #num-str]
      v(2pt)
    }
    block(below: 12pt)[
      #text(size: 18pt, weight: "bold", fill: primary)[#it.body]
      #v(4pt)
      #line(length: 100%, stroke: 1.5pt + primary)
    ]
  }

  show heading.where(level: 2): it => {
    v(10pt)
    block(below: 6pt)[
      #text(size: 13pt, weight: "bold", fill: primary)[#it]
    ]
  }

  show heading.where(level: 3): it => {
    v(7pt)
    block(below: 4pt)[
      #text(size: 11pt, weight: "bold", fill: ink)[#it]
    ]
  }

  // =========================================================================
  // 1. CAPA
  // =========================================================================
  page(margin: 0pt, header: none, footer: none)[
    #box(width: 100%, height: 100%, fill: white)[
      // Faixa lateral arquitetural
      #place(left + top, rect(width: 14mm, height: 100%, fill: primary))
      #place(left + top, dx: 14mm, rect(width: 2.5mm, height: 100%, fill: accent))

      #pad(left: 28mm, right: 20mm, top: 38mm, bottom: 24mm)[
        #box(
          fill: primary.lighten(90%),
          stroke: 0.6pt + primary.lighten(50%),
          radius: 3pt,
          inset: (x: 8pt, y: 4pt),
        )[
          #text(size: 8.5pt, weight: "bold", fill: primary, tracking: 0.06em)[
            GUIA TÉCNICO DE ENGENHARIA & OPERAÇÕES
          ]
        ]

        #v(18pt)
        #text(size: 30pt, weight: "bold", fill: primary, tracking: -0.02em)[#title]
        #v(10pt)
        #text(size: 14pt, fill: muted)[#subtitle]

        #v(24pt)
        #line(length: 48mm, stroke: 2.5pt + accent)
        #v(24pt)

        #block(
          width: 100%,
          fill: surface,
          stroke: 0.6pt + border,
          radius: 4pt,
          inset: 14pt,
        )[
          #grid(
            columns: (auto, 1fr),
            row-gutter: 8pt,
            column-gutter: 14pt,
            text(size: 9pt, weight: "bold", fill: primary)[Plataforma-Alvo:],
            text(size: 9pt, fill: ink)[#target-os],
            text(size: 9pt, weight: "bold", fill: primary)[Versão:],
            text(size: 9pt, fill: ink)[#version],
            text(size: 9pt, weight: "bold", fill: primary)[Público:],
            text(size: 9pt, fill: ink)[Desenvolvedores, DevOps, SREs e SysAdmins Linux],
            text(size: 9pt, weight: "bold", fill: primary)[Autoria:],
            text(size: 9pt, fill: ink)[#author],
          )
        ]

        #v(1fr)
        #text(size: 8.5pt, fill: muted)[
          Compilado com Typst · Fontes embutidas sem ligaduras de código (`calt: 0`) para cópia fiel de comandos.
        ]
      ]
    ]
  ]

  // =========================================================================
  // 2. SOBRE & SUMÁRIO
  // =========================================================================
  set page(
    paper: "a4",
    margin: page-margin,
    header: none,
    footer: context {
      set text(size: 8pt, fill: muted)
      line(length: 100%, stroke: 0.4pt + border)
      v(4pt)
      grid(
        columns: (1fr, auto),
        [#title · #version],
        [Página #counter(page).display("1 de 1", both: true)],
      )
    },
  )

  heading(level: 1, numbering: none, outlined: false)[Sobre Este Guia]
  [
    Este documento foi projetado para eliminar o atrito na transição de estações de trabalho *GNU/Linux* para *macOS (Darwin/BSD)* em hardware *Apple Silicon (`arm64`)*.

    Em vez de repetir conceitos básicos de linha de comando, o guia mapeia diretamente modelos mentais, userland, segurança em camadas (SIP, TCC, Code Signing), gerenciamento de serviços (`launchd`), observabilidade, rede e virtualização.

    #callout("dica", title: "Como usar este PDF")[
      - Use o *Sumário* abaixo ou a árvore de marcadores (*Bookmarks*) do leitor para navegar até o nível de subseção.
      - Todos os blocos de código têm ligaduras desativadas (`calt: 0`) e são validados em CI para execução direta após copiar e colar.
      - Os scripts completos residem na pasta `snippets/` do repositório oficial.
    ]
  ]

  pagebreak()
  outline(
    title: [Sumário],
    depth: 3,
    indent: 1.4em,
  )

  // =========================================================================
  // 3. CORPO COM CABEÇALHO E RODAPÉ DINÂMICOS
  // =========================================================================
  set page(
    paper: "a4",
    margin: page-margin,
    header: context {
      let current-page = here().page()
      let on-page = query(selector(heading.where(level: 1))).filter(h => h.location().page() == current-page)
      if on-page.len() == 0 {
        let headings = query(selector(heading.where(level: 1)).before(here()))
        let current = if headings.len() > 0 { headings.last().body } else { title }
        set text(size: 8pt, fill: muted)
        grid(
          columns: (1fr, auto),
          [#current],
          [#target-os],
        )
        v(3pt)
        line(length: 100%, stroke: 0.4pt + border)
      }
    },
    footer: context {
      set text(size: 8pt, fill: muted)
      line(length: 100%, stroke: 0.4pt + border)
      v(4pt)
      grid(
        columns: (1fr, auto),
        [#title · #version],
        [Página #counter(page).display("1 de 1", both: true)],
      )
    },
  )

  body
}
