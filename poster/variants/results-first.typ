// Variant A, results first: an asymmetric grid of one part method to two parts
// results, the verdicts as the first thing on the right and the main figure as
// large as the page allows. IBM Plex Sans throughout, white paper, no boxes.

#import "content.typ": *

#let ink = rgb("#111111")
#let muted = rgb("#4a4a48")
#let rule = rgb("#bdbcb7")

#set page(paper: "a0", margin: (x: 3cm, top: 3cm, bottom: 2.5cm))
#set text(font: "IBM Plex Sans", size: 26pt, fill: ink, lang: "en", hyphenate: false)
#set par(justify: false, leading: 0.55em, spacing: 0.9em)
#show math.equation: set text(font: "New Computer Modern Math")
#show raw: set text(font: "DejaVu Sans Mono", size: 0.85em)
#show strong: set text(weight: "semibold")

#let section(head, body) = block(width: 100%, breakable: false)[
  #block(
    width: 100%,
    inset: (bottom: 0.35em),
    stroke: (bottom: 3pt + ink),
    text(size: 40pt, weight: "bold", head),
  )
  #v(0.2em)
  #body
]

#let caption(body) = text(size: 22pt, fill: muted, body)

#let verdict(colour, head, body) = block(
  width: 100%,
  inset: (left: 1.2cm, y: 0.6cm, right: 0.6cm),
  stroke: (left: 12pt + colour),
  fill: colour.lighten(90%),
)[
  #text(size: 44pt, weight: "bold", head)
  #v(0.1em)
  #body
]

// Header
#grid(
  columns: (1fr, auto),
  align: (left + bottom, right + bottom),
  [
    #text(size: 140pt, weight: "bold", tracking: -0.02em, title)
    #v(0.1em)
    #text(size: 50pt, subtitle)
  ],
  [],
)
#v(0.6cm)
#text(size: 38pt, fill: muted)[#authors.join[ · ] #h(1fr) #affiliation]
#v(0.4cm)
#line(length: 100%, stroke: 6pt + ink)
#v(1.1cm)

// The answer first, across the page.
#grid(
  columns: (3fr, 2fr),
  column-gutter: 1.6cm,
  verdict(adpo-orange, verdict-1-head, verdict-1),
  verdict(ablation-green, verdict-2-head, verdict-2),
)
#v(1.1cm)

// The evidence, the main figure as wide as the text beside it allows.
#grid(
  columns: (1fr, 1fr),
  column-gutter: 1.6cm,
  row-gutter: 1.4cm,
  section(heads.quality)[
    #image(fig-quality, width: 100%)
    #caption(quality-caption)
  ],
  section(heads.labels)[
    #align(center, image(fig-labels, width: 82%))
    #caption(labels-caption)
  ],
  section(heads.benchmarks)[
    #image(fig-benchmarks, width: 100%)
    #caption(benchmarks-caption)
  ],
  section(heads.confidence)[
    #table(
      columns: (1fr, auto, auto, auto),
      align: (left, right, right, right),
      stroke: none,
      inset: (x: 0.25em, y: 0.2em),
      table.hline(stroke: 2pt + ink),
      table.header(..confidence-header.map(h => text(weight: "semibold", h))),
      table.hline(stroke: 1.5pt + ink),
      ..confidence-rows.flatten(),
      table.hline(stroke: 2pt + ink),
    )
    #caption(confidence)
  ],
)
#v(1.1cm)

// The question and the method, for whoever stays to read.
#grid(
  columns: (1fr, 1fr, 1fr, 1fr),
  column-gutter: 1.4cm,
  stack(spacing: 1.2cm, section(heads.claim, claim), section(heads.claims)[
    #enum(tight: false, spacing: 0.6em, claim-1, claim-2)
  ]),
  stack(spacing: 1.2cm, section(heads.decides, decides), section(heads.authors-code, authors-code)),
  section(heads.setup, setup),
  stack(spacing: 1.2cm, section(heads.trainer, trainer), section(heads.code-data, code-data)),
)
