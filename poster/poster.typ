// The poster for the session on 15 December 2026, A0 landscape.
// Build it with `just poster`: the figures come from results/ first.
// White paper, navy ink, gold rules, small capitals for the headings and
// Libertinus Serif throughout; the text is in content.typ, the columns in
// layout.typ.

#import "layout.typ": *

#set page(paper: "a0", flipped: true, margin: margin)
#set text(font: serif, size: 31pt, fill: navy, lang: "en", number-type: "lining")
#set par(justify: true, leading: 0.5em, spacing: 0.8em)
#show math.equation: set text(font: "New Computer Modern Math")
#show raw: set text(font: "DejaVu Sans Mono", size: 0.78em)
#show table: set par(justify: false)

#let section(head, body) = block(width: 100%, breakable: false, above: 0.6cm)[
  #text(size: 42pt, fill: navy, smallcaps(head))
  #v(-0.5em)
  #line(length: 100%, stroke: 2pt + gold)
  #v(-0.15em)
  #body
]
#let verdict(head, body) = block(width: 100%, inset: (left: 0.9cm, y: 0.2cm), stroke: (left: 6pt + gold))[
  #set par(justify: false)
  #text(size: 36pt, weight: "bold", head)
  #v(-0.3em)
  #body
]
#let caption(body) = text(size: 25pt, fill: muted, style: "italic", body)

// The university's logo in the room left of the centred title.
#let header = {
  place(left + top, dy: 0.4cm, image("uzh-logo.svg", height: 6.2cm))
  align(center)[
    #text(size: 130pt, weight: "bold", title)
    #v(-0.45em)
    #text(size: 48pt, subtitle)
    #v(-0.3em)
    #text(size: 38pt)[#authors.join[ · ]]
    #h(0.6em)
    #text(size: 32pt, fill: gold-dark, style: "italic", affiliation)
    #h(0.6em)
    #text(size: 26pt, fill: muted, raw("github.com/btwbrauer/rlhf-active-queries"))
    #v(-0.1em)
    #line(length: 100%, stroke: 6pt + navy)
    #v(-0.75em)
    #line(length: 100%, stroke: 2pt + gold)
  ]
}

#columns(header, section, verdict, caption, below-header: 0.6cm)
