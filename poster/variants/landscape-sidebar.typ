// Landscape draft 2, CV sidebar: a navy column down the left edge, as on the
// CV, holds who we are, the question and the method in white and gold; the
// white page beside it carries the title, the verdicts and the evidence.
// Libertinus Serif for title and headings, Source Sans 3 for the text.

#import "landscape-kit.typ": *

#let bleed = 0cm // 3mm if the print shop asks for bleed
#let bar = side + margin + bleed // the sidebar, from the paper's edge

#set page(
  width: 1189mm + 2 * bleed,
  height: 841mm + 2 * bleed,
  margin: (left: bar + gutter, rest: margin + bleed),
  background: place(left + top, rect(width: bar + 0.6cm, height: 100%, fill: navy)),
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
// In the sidebar: gold headings, white text.
#let side-section(head, body) = block(width: 100%, breakable: false, above: 0.6cm)[
  #text(font: serif, size: 40pt, weight: "bold", fill: gold, head)
  #v(-0.45em)
  #line(length: 100%, stroke: 2pt + gold.transparentize(40%))
  #v(-0.15em)
  #set text(fill: white)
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

// The sidebar, placed on its navy ground left of the page's margin.
#place(left + top, dx: -(side + gutter), block(width: side, height: 100%)[
  #set text(fill: white)
  #text(size: 34pt, weight: "semibold")[#authors.join(linebreak())]
  #v(-0.3em)
  #text(size: 26pt, fill: gold, affiliation)
  #v(-0.3em)
  #text(size: 22pt, fill: white.darken(20%), raw("github.com/btwbrauer/rlhf-active-queries"))
  #v(1fr)
  #spread(..left-parts(side-section, schematic-args: (axis: white.darken(25%))))
])

#grid(
  columns: (1fr, side),
  rows: (auto, 1cm, 1fr),
  column-gutter: gutter,
  grid.cell(colspan: 2)[
    #text(font: serif, size: 130pt, weight: "bold", title)
    #v(-0.35em)
    #text(size: 46pt, fill: steel, subtitle)
    #v(-0.2em)
    #line(length: 100%, stroke: 3pt + gold)
  ],
  grid.cell(colspan: 2, []),
  spread(..centre-parts(section, verdict, caption)),
  spread(..right-parts(section, caption)),
)
