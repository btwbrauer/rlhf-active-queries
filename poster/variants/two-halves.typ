// Variant D, two halves: a classic academic page in Libertinus Serif, which
// Typst has built in, so nothing new to install. The left half is what the
// paper claims and how we tested it, the right half what we found, each under
// a running head; small capitals and rules instead of boxes, one dark red.

#import "content.typ": *

#let ink = rgb("#161412")
#let muted = rgb("#4f4a44")
#let red = rgb("#8f1d21")

#set page(paper: "a0", margin: (x: 3cm, top: 3cm, bottom: 2.6cm))
#set text(font: "Libertinus Serif", size: 30pt, fill: ink, lang: "en", number-type: "lining")
#set par(justify: true, leading: 0.55em, spacing: 0.85em)
#show math.equation: set text(font: "New Computer Modern Math")
#show raw: set text(font: "DejaVu Sans Mono", size: 0.8em)
#show table: set par(justify: false)

#let section(head, body) = block(width: 100%, breakable: false, above: 1.4cm)[
  #text(size: 40pt, fill: red, smallcaps(head))
  #v(-0.3em)
  #body
]

#let caption(body) = text(size: 25pt, fill: muted, style: "italic", body)

#let running(word) = block(width: 100%, stroke: (bottom: 4pt + ink), inset: (bottom: 0.4em))[
  #text(size: 54pt, weight: "bold", word)
]

// Title, centred as on a journal's first page.
#align(center)[
  #text(size: 150pt, weight: "bold", title)
  #v(-0.1em)
  #text(size: 50pt, subtitle)
  #v(0.1em)
  #text(size: 40pt)[#authors.join[ · ]]
  #linebreak()
  #text(size: 34pt, fill: muted, style: "italic", affiliation)
]
#v(0.4cm)
#line(length: 100%, stroke: 2pt + ink)
#v(-0.6cm)
#line(length: 100%, stroke: 6pt + ink)
#v(1cm)

#grid(
  columns: (1fr, 1fr),
  column-gutter: 3cm,
  [
    #running[The claim, and how we test it]
    #section(heads.claim, claim)
    #section(heads.claims)[
      #enum(tight: false, spacing: 0.6em, claim-1, claim-2)
    ]
    #section(heads.decides, decides)
    #section(heads.setup, setup)
    #section(heads.trainer, trainer)
    #section(heads.labels)[
      #image(fig-labels, width: 100%)
      #caption(labels-caption)
    ]
    #section(heads.authors-code, authors-code)
    #section(heads.code-data, code-data)
  ],
  [
    #running[What we found]
    #block(width: 100%, above: 1.4cm, inset: (left: 1cm), stroke: (left: 6pt + red))[
      #block(below: 0.4em, text(size: 40pt, weight: "bold", verdict-1-head))
      #verdict-1
      #block(above: 1em, below: 0.4em, text(size: 40pt, weight: "bold", verdict-2-head))
      #verdict-2
    ]
    #section(heads.quality)[
      #image(fig-quality, width: 100%)
      #caption(quality-caption)
    ]
    #section(heads.benchmarks)[
      #image(fig-benchmarks, width: 100%)
      #caption(benchmarks-caption)
    ]
    #section(heads.confidence)[
      #table(
        columns: (1fr, auto, auto, auto),
        align: (left, right, right, right),
        stroke: none,
        inset: (x: 0.3em, y: 0.18em),
        table.hline(stroke: 2pt + ink),
        table.header(..confidence-header.map(h => smallcaps(h))),
        table.hline(stroke: 1.5pt + ink),
        ..confidence-rows.flatten(),
        table.hline(stroke: 2pt + ink),
      )
      #confidence
    ]
  ],
)
