// Variant C, triptych: three columns that read as question, evidence and
// answer, the middle one twice as wide so the figures carry the page. Each
// column opens with a coloured kicker; the answer column takes ADPO's orange.
// Fira Sans with Fira Math, so formulas match the text.

#import "content.typ": *

#let ink = rgb("#141414")
#let muted = rgb("#4d4c49")
#let slate = rgb("#33414f")
#let tint = rgb("#f2efe8")

#set page(paper: "a0", margin: (x: 2.8cm, top: 2.8cm, bottom: 2.4cm))
#set text(font: "Fira Sans", size: 28pt, fill: ink, lang: "en", hyphenate: false)
#set par(justify: false, leading: 0.52em, spacing: 0.85em)
#show math.equation: set text(font: "Fira Math Book")
#show raw: set text(font: "DejaVu Sans Mono", size: 0.85em)
#show strong: set text(weight: "bold")

#let section(head, body) = block(width: 100%, breakable: false, above: 1.6cm)[
  #text(size: 36pt, weight: "bold", head)
  #v(-0.25em)
  #body
]

#let caption(body) = text(size: 24pt, fill: muted, body)

#let kicker(colour, word) = block(
  width: 100%,
  inset: (x: 0.7cm, y: 0.45cm),
  fill: colour,
  text(size: 44pt, weight: "bold", fill: white, tracking: 0.04em, upper(word)),
)

// Title, flush left over the whole width.
#text(size: 150pt, weight: "bold", tracking: -0.015em, title)
#v(-0.2em)
#text(size: 50pt, subtitle)
#v(0.2em)
#text(size: 36pt, fill: muted)[#authors.join[ · ] #h(1fr) #affiliation]
#v(1.6cm)

#grid(
  columns: (1fr, 2fr, 1fr),
  column-gutter: 1.8cm,
  // The question and the method.
  [
    #kicker(slate)[Question]
    #section(heads.claim, claim)
    #section(heads.claims)[
      #enum(tight: false, spacing: 0.6em, claim-1, claim-2)
    ]
    #v(0.6cm)
    #kicker(slate)[Method]
    #section(heads.decides, decides)
    #section(heads.setup, setup)
    #section(heads.trainer, trainer)
  ],
  // The evidence.
  [
    #kicker(dpo-blue)[Evidence]
    #section(heads.quality)[
      #image(fig-quality, width: 100%)
      #caption(quality-caption)
    ]
    #section(heads.benchmarks)[
      #image(fig-benchmarks, width: 100%)
      #caption(benchmarks-caption)
    ]
    #section(heads.labels)[
      #grid(
        columns: (2fr, 1fr),
        column-gutter: 1cm,
        align: bottom,
        image(fig-labels, width: 100%), caption(labels-caption),
      )
    ]
  ],
  // The answer.
  [
    #kicker(adpo-orange)[Answer]
    #block(width: 100%, fill: tint, inset: 0.8cm, above: 1.3cm)[
      #text(size: 34pt, weight: "bold", verdict-1-head)
      #v(-0.2em)
      #verdict-1
    ]
    #block(width: 100%, fill: tint, inset: 0.8cm, above: 0.8cm)[
      #text(size: 34pt, weight: "bold", verdict-2-head)
      #v(-0.2em)
      #verdict-2
    ]
    #section(heads.confidence)[
      #table(
        columns: (1fr, auto, auto, auto),
        align: (left, right, right, right),
        stroke: none,
        inset: (x: 0.2em, y: 0.18em),
        table.hline(stroke: 2pt + ink),
        table.header(..confidence-header.map(h => text(weight: "bold", h))),
        table.hline(stroke: 1.5pt + ink),
        ..confidence-rows.flatten(),
        table.hline(stroke: 2pt + ink),
      )
      #confidence
    ]
    #section(heads.authors-code, authors-code)
    #section(heads.code-data, code-data)
  ],
)
