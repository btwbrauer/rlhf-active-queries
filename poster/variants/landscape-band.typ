// Landscape draft 1, navy band: the title on a navy band to the paper's edge
// with a gold rule under it, as on the CV, then three columns on white.
// Libertinus Serif for title and headings, Source Sans 3 for the text.

#import "landscape-kit.typ": *

#let bleed = 0cm // 3mm if the print shop asks for bleed

#set page(
  width: 1189mm + 2 * bleed,
  height: 841mm + 2 * bleed,
  margin: (x: margin + bleed, top: 0cm, bottom: margin + bleed),
)
#set text(font: sans, size: 30pt, fill: navy, lang: "en", hyphenate: false)
#set par(justify: false, leading: 0.5em, spacing: 0.8em)
#show math.equation: set text(font: "New Computer Modern Math")
#show raw: set text(font: "DejaVu Sans Mono", size: 0.82em)
#show strong: set text(weight: "semibold")

#let section(head, body) = block(width: 100%, breakable: false, above: 0.6cm)[
  #text(font: serif, size: 40pt, weight: "bold", head)
  #v(-0.45em)
  #line(length: 100%, stroke: 2.5pt + gold)
  #v(-0.15em)
  #body
]
#let verdict(head, body) = block(
  width: 100%,
  inset: (left: 0.9cm, rest: 0.7cm),
  fill: tint,
  stroke: (left: 8pt + gold),
)[
  #text(font: serif, size: 34pt, weight: "bold", head)
  #v(-0.3em)
  #body
]
#let caption(body) = text(size: 24pt, fill: muted, body)

// Title band, to the paper's edges, with the CV's gold rule under it.
#let header = move(dx: -(margin + bleed), stack(
  block(
    width: 100% + 2 * (margin + bleed),
    inset: (x: margin + bleed, top: margin + bleed, bottom: 1.4cm),
    fill: navy,
    {
      set text(fill: white)
      grid(
        columns: (1fr, auto),
        align: (left + bottom, right + bottom),
        [
          #text(font: serif, size: 120pt, weight: "bold", title)
          #v(-0.3em)
          #text(size: 44pt, fill: white.darken(12%), subtitle)
        ],
        [
          #set align(right)
          #text(size: 36pt, weight: "semibold", authors.join[ · ])
          #v(-0.4em)
          #text(size: 28pt, fill: gold, affiliation)
          #v(-0.4em)
          #text(size: 24pt, fill: white.darken(20%), raw("github.com/btwbrauer/rlhf-active-queries"))
        ],
      )
    },
  ),
  block(width: 100% + 2 * (margin + bleed), height: 0.5cm, fill: gold),
))

#columns(header, section, verdict, caption)
