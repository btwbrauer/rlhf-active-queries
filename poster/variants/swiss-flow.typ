// Variant B, Swiss flow: a dark band for the title, three columns of numbered
// sections that flow like a journal page, and the evidence as one band across
// the page with the verdicts under it on the same dark ground as the title.
// Source Sans 3, which sets more words to the line than Plex at the same size.

#import "content.typ": *

#let night = rgb("#16202e")
#let ink = rgb("#121212")
#let muted = rgb("#4b4b49")
#let paper = white
#let bleed = 0cm // 3mm for a print shop that asks for bleed, see the artifact
#let margin = 3cm

#set page(
  width: 841mm + 2 * bleed,
  height: 1189mm + 2 * bleed,
  margin: (x: margin + bleed, top: margin + bleed, bottom: margin + bleed),
  columns: 3,
)
#set columns(gutter: 2.2cm)
#set text(font: "Source Sans 3", size: 28pt, fill: ink, lang: "en", hyphenate: false)
#set par(justify: false, leading: 0.5em, spacing: 0.85em)
#show math.equation: set text(font: "New Computer Modern Math")
#show raw: set text(font: "DejaVu Sans Mono", size: 0.82em)
#show strong: set text(weight: "bold")

#let number = counter("section")
#let section(head, body) = block(width: 100%, breakable: false, above: 1.3cm)[
  #number.step()
  #grid(
    columns: (auto, 1fr),
    column-gutter: 0.5em,
    align: bottom,
    text(size: 64pt, weight: "black", fill: adpo-orange, context number.display("01")),
    text(size: 40pt, weight: "bold", head),
  )
  #v(-0.3em)
  #line(length: 100%, stroke: 3pt + ink)
  #v(-0.2em)
  #body
]

#let caption(body) = text(size: 24pt, fill: muted, body)

// The title band, to the paper's edge.
#place(top, float: true, scope: "parent", clearance: 1.6cm, block(
  width: 100% + 2 * (margin + bleed),
  outset: (top: margin + bleed),
  inset: (x: margin + bleed, bottom: 2.2cm, top: 0.4cm),
  fill: night,
  {
    set text(fill: white)
    text(size: 150pt, weight: "black", tracking: -0.01em, title)
    v(0.2em)
    text(size: 50pt, subtitle)
    v(0.6em)
    text(size: 38pt, fill: white.darken(18%))[#authors.join[ · ] #h(1fr) #affiliation]
  },
)) <band>
#show <band>: it => move(dx: -(margin + bleed), it)
#show <foot>: it => move(dx: -(margin + bleed), it)

// The evidence and the answer, across the page at its foot.
#place(bottom, float: true, scope: "parent", clearance: 1.6cm)[
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 2.2cm,
    align: top,
    [
      #text(size: 40pt, weight: "bold", heads.quality)
      #image(fig-quality, width: 100%)
      #caption(quality-caption)
    ],
    [
      #text(size: 40pt, weight: "bold", heads.benchmarks)
      #image(fig-benchmarks, width: 100%)
      #caption(benchmarks-caption)
      #v(1cm)
      #text(size: 40pt, weight: "bold", heads.labels)
      #grid(
        columns: (1.5fr, 1fr),
        column-gutter: 1cm,
        align: bottom,
        image(fig-labels, width: 100%),
        caption(labels-caption),
      )
    ],
  )
  #v(1.6cm)
  #block(
    width: 100% + 2 * (margin + bleed),
    inset: (x: margin + bleed, top: 1.4cm, bottom: 0.4cm),
    outset: (bottom: margin + bleed),
    fill: night,
  )[
    #set text(fill: white)
    #text(size: 40pt, weight: "bold", fill: adpo-orange, upper(heads.verdicts))
    #v(0.3em)
    #grid(
      columns: (3fr, 2fr),
      column-gutter: 2.2cm,
      align: top,
      [
        #text(size: 46pt, weight: "bold", verdict-1-head)
        #v(0.1em)
        #verdict-1
      ],
      [
        #text(size: 46pt, weight: "bold", verdict-2-head)
        #v(0.1em)
        #verdict-2
      ],
    )
  ] <foot>
]

#section(heads.claim, claim)
#section(heads.claims)[
  #enum(tight: false, spacing: 0.6em, claim-1, claim-2)
]
#section(heads.decides, decides)
#section(heads.setup, setup)
#section(heads.trainer, trainer)
#section(heads.confidence)[
  #table(
    columns: (1fr, auto, auto, auto),
    align: (left, right, right, right),
    stroke: none,
    inset: (x: 0.25em, y: 0.18em),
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
