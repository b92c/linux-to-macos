#import "theme.typ": *

// Callout semântico não-quebrável
#let callout(kind, title: auto, body) = {
  let style = callout-styles.at(
    kind,
    default: callout-styles.dica,
  )
  let heading-text = if title == auto { style.label } else { style.label + " — " + title }

  block(
    breakable: false,
    width: 100%,
    fill: style.bg,
    stroke: (left: 3pt + style.accent, rest: 0.5pt + style.accent.lighten(65%)),
    radius: (right: 4pt),
    inset: (x: 11pt, y: 9pt),
    above: 10pt,
    below: 10pt,
  )[
    #text(weight: "bold", size: 8.5pt, fill: style.title-fg, tracking: 0.02em)[#heading-text]
    #v(3pt)
    #set text(size: 9.5pt, fill: ink)
    #body
  ]
}

// Tabela comparativa padronizada (cabeçalho repetível entre páginas)
#let compare-table(
  columns: (1fr, 1fr),
  headers: ([Linux (GNU/systemd)], [macOS (BSD/launchd)]),
  breakable: auto,
  ..rows,
) = {
  let col-count = if type(columns) == array { columns.len() } else if type(columns) == int { columns } else { headers.len() }
  let cells = rows.pos()
  let row-count = calc.div-euclid(cells.len(), col-count)
  let can-break = if breakable == auto { row-count > 6 } else { breakable }

  block(breakable: can-break, width: 100%, above: 8pt, below: 10pt)[
    #set text(size: 9pt)
    #table(
      columns: columns,
      inset: (x: 8pt, y: 6pt),
      stroke: 0.5pt + border,
      fill: (x, y) => if y == 0 { primary } else if calc.odd(y) { white } else { stripe },
      table.header(
        repeat: true,
        ..headers.map(h => {
          in-dark-header.update(true)
          text(fill: white, weight: "bold", size: 9pt)[#h]
          in-dark-header.update(false)
        }),
      ),
      ..cells,
    )
  ]
}

// Inclusão de snippet externo a partir da raiz do projeto (Single Source of Truth)
#let code-snippet(path, lang: "bash", title: none, breakable: auto) = {
  let norm-path = if path.starts-with("/") { path } else { "/" + path }
  let content = read(norm-path).trim(at: end)
  let line-count = content.split("\n").len()
  let can-break = if breakable == auto { line-count >= 25 } else { breakable }
  let label-text = if title != none { title } else { path }

  block(
    breakable: can-break,
    width: 100%,
    stroke: 0.6pt + border,
    radius: 4pt,
    clip: true,
    above: 8pt,
    below: 10pt,
  )[
    #block(
      width: 100%,
      fill: primary.lighten(88%),
      inset: (x: 9pt, y: 5pt),
      below: 0pt,
    )[
      #grid(
        columns: (1fr, auto),
        align: (left + horizon, right + horizon),
        text(size: 8.5pt, weight: "bold", fill: primary)[#label-text],
        text(font: code-fonts, size: 7.5pt, fill: muted)[#upper(lang) · #line-count linhas],
      )
    ]
    #block(
      width: 100%,
      fill: code-bg,
      inset: (x: 9pt, y: 8pt),
      above: 0pt,
      below: 0pt,
    )[
      #in-code-card.update(true)
      #raw(content, lang: lang, block: true)
      #in-code-card.update(false)
    ]
  ]
}

// Comparação lado a lado de blocos de código
#let code-compare(
  linux-code,
  macos-code,
  lang: "bash",
  linux-title: "Linux (GNU/systemd)",
  macos-title: "macOS (BSD/launchd)",
) = {
  let render-code(c) = {
    in-code-card.update(true)
    if type(c) == str {
      raw(c.trim(at: end), lang: lang, block: true)
    } else {
      c
    }
    in-code-card.update(false)
  }

  block(breakable: false, width: 100%, above: 8pt, below: 10pt)[
    #grid(
      columns: (1fr, 1fr),
      gutter: 8pt,
      block(
        width: 100%,
        stroke: 0.6pt + border,
        radius: 4pt,
        clip: true,
      )[
        #block(width: 100%, fill: primary.lighten(88%), inset: (x: 8pt, y: 4pt), below: 0pt)[
          #text(size: 8pt, weight: "bold", fill: primary)[#linux-title]
        ]
        #block(width: 100%, fill: code-bg, inset: (x: 8pt, y: 7pt), above: 0pt)[
          #render-code(linux-code)
        ]
      ],
      block(
        width: 100%,
        stroke: 0.6pt + border,
        radius: 4pt,
        clip: true,
      )[
        #block(width: 100%, fill: primary.lighten(88%), inset: (x: 8pt, y: 4pt), below: 0pt)[
          #text(size: 8pt, weight: "bold", fill: primary)[#macos-title]
        ]
        #block(width: 100%, fill: code-bg, inset: (x: 8pt, y: 7pt), above: 0pt)[
          #render-code(macos-code)
        ]
      ],
    )
  ]
}

// Caixa introdutória de capítulo
#let chapter-intro(objective, topics) = {
  block(
    breakable: false,
    width: 100%,
    fill: surface,
    stroke: 0.6pt + border,
    radius: 4pt,
    inset: 11pt,
    above: 6pt,
    below: 12pt,
  )[
    #text(size: 8.5pt, weight: "bold", fill: primary, tracking: 0.04em)[OBJETIVO DO CAPÍTULO]
    #v(2pt)
    #text(size: 9.5pt, fill: ink)[#objective]
    #v(6pt)
    #text(size: 8.5pt, weight: "bold", fill: primary, tracking: 0.04em)[TÓPICOS-CHAVE]
    #v(2pt)
    #set text(size: 9pt, fill: muted)
    #topics
  ]
}
