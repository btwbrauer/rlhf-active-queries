// The poster for the session on 15 December 2026, A0 portrait.
// Build it with `just poster`: the figures come from results/ first.
// White paper, navy ink, gold rules, letterspaced small capitals for the
// headings and Libertinus Serif throughout, flush left; the text is in
// content.typ, the grid and the bands of the page in layout.typ.

#import "layout.typ": *

#set page(paper: "a0", margin: (rest: margin, bottom: 1.25cm))
#set text(font: serif, size: body-size, fill: navy, lang: "en", number-type: "lining")
#set par(justify: false, leading: 0.45em, spacing: 0.75em)
#show math.equation: set text(font: "New Computer Modern Math")
#show raw: set text(font: "DejaVu Sans Mono", size: 0.8em)

// A heading: letterspaced small capitals over a gold rule, more space above
// than below, so it binds to its text.
#let section(head, body) = block(width: 100%, breakable: false)[
  #text(size: 50pt, weight: "bold", tracking: 0.06em, smallcaps(head))
  #v(-0.55em)
  #line(length: 100%, stroke: 2pt + gold)
  #v(-0.1em)
  #body
]
#let caption(body) = text(size: 24pt, fill: muted, style: "italic", body)

// The logo and the QR code each take one column of the grid, the title the
// four between them; all three hang from one line, the title's cap height.
#let header = {
  set text(top-edge: "cap-height")
  let side = (79.7cm - 5 * gutter) / 6
  grid(
    columns: (side, 1fr, side),
    column-gutter: gutter,
    align: (left + top, center + top, right + top),
    image("uzh-logo.svg", width: side),
    [
      #text(size: 100pt, weight: "bold", title)
      #v(0.1em)
      #text(size: 34pt, subtitle)
      #v(-0.1em)
      #text(size: 38pt)[#authors.join[ · ]]
      #v(-0.2em)
      #text(size: 30pt, fill: gold-dark, style: "italic", affiliation)
    ],
    stack(
      dir: ttb,
      spacing: 0.35cm,
      align(right, image("qr-repo.svg", width: 7.6cm)),
      align(right, text(size: 24pt, fill: muted, style: "italic", qr-label)),
      // Broken after the owner, so the address never splits inside a name.
      align(right, text(size: 22pt, fill: muted, raw(address.replace("/rlhf", "/\nrlhf")))),
    ),
  )
  v(0.5cm)
  line(length: 100%, stroke: 6pt + navy)
  v(-0.75em)
  line(length: 100%, stroke: 2pt + gold)
}

#bands(header, section, caption)
