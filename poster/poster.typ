// The poster for the session on 15 December 2026, A0 portrait.
// Build it with `just poster`: the figures come from results/ first.
// White paper, navy ink, gold rules, small capitals for the headings and
// Libertinus Serif throughout; the text is in content.typ, the bands of the
// page in layout.typ.

#import "layout.typ": *

#set page(paper: "a0", margin: margin)
#set text(font: serif, size: 28pt, fill: navy, lang: "en", number-type: "lining")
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

// The university's logo left of the centred title, the code's address and
// its QR code right of it.
#let header = {
  grid(
    columns: (13cm, 1fr, 13cm),
    align: (left + horizon, center + horizon, right + horizon),
    image("uzh-logo.svg", width: 12cm),
    [
      #text(size: 118pt, weight: "bold", title)
      #v(-0.5em)
      #text(size: 38pt, subtitle)
      #v(-0.2em)
      #text(size: 38pt)[#authors.join[ · ]]
      #v(-0.4em)
      #text(size: 30pt, fill: gold-dark, style: "italic", affiliation)
    ],
    stack(
      dir: ttb,
      spacing: 0.4cm,
      align(right, image("qr-repo.svg", width: 8.5cm)),
      align(right, text(size: 21pt, fill: muted, raw("github.com/btwbrauer/rlhf-active-queries"))),
    ),
  )
  v(0.2cm)
  line(length: 100%, stroke: 6pt + navy)
  v(-0.75em)
  line(length: 100%, stroke: 2pt + gold)
}

#bands(header, section, verdict, caption, below-header: 0.6cm)
