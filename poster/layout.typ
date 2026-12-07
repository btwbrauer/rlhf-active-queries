// The poster's layout: the palette, the grid, the schematic of ADPO's decision
// and the bands of the A0 portrait page. poster.typ sets page and type and
// passes in how a section and a caption look.
//
// One grid for everything: six columns with one gutter, so a band holds the
// full width, two halves of three columns or three thirds of two, and every
// edge on the page is a column edge. Vertical space comes in whole lines of
// the body text, `unit`, and the room left over goes evenly between the bands.

#import "content.typ": *

#let navy = rgb("#1a2b3c")
#let gold = rgb("#b99b59")
#let gold-dark = rgb("#9a7424")
#let steel = rgb("#2a6496")
#let muted = rgb("#5a6068")
#let tint = rgb("#f4efe3")

#let serif = "Libertinus Serif"
#let sans = "Source Sans 3"

// A0 portrait is 84.1 cm wide: 79.7 cm between the margins, six columns of
// 11.95 cm with gutters of 1.6 cm. A half is 39.05 cm, what the poster's small
// figures are drawn for; the full width is what the main figure is drawn for.
#let margin = 2.2cm
#let gutter = 1.6cm
#let body-size = 30pt
#let unit = 1.2cm

#let halves(left, right) = grid(columns: (1fr, 1fr), column-gutter: gutter, left, right)
#let thirds(..cells) = grid(columns: (1fr, 1fr, 1fr), column-gutter: gutter, ..cells)

// The decision, drawn: the margin m on one axis, the band |m| ≤ γ in gold.
#let schematic(label-size: 29pt) = {
  set text(size: label-size, fill: navy)
  let cell(fill, body) = block(
    width: 100%,
    height: 3.4cm,
    fill: fill,
    inset: 0.4cm,
    align(center + horizon, body),
  )
  grid(
    columns: (1fr, 1.1fr, 1fr),
    cell(steel.lighten(82%))[sure: use a pseudo-label \ $"sign"(m) = -1$],
    cell(gold.lighten(55%))[*$abs(m) <= gamma$: unsure* \ ask for the label],
    cell(steel.lighten(82%))[sure: use a pseudo-label \ $"sign"(m) = +1$],
  )
  v(0.2cm)
  grid(
    columns: (1fr, 1.1fr, 1fr),
    align: (left, center, right),
    text(fill: muted)[$arrow.l m$],
    grid(
      columns: (1fr, 1fr),
      align: (left, right),
      text(fill: muted)[$-gamma$],
      text(fill: muted)[$+gamma$],
    ),
    text(fill: muted)[$m arrow.r$],
  )
}

#let shown(path, body, caption) = {
  image(path, width: 100%)
  v(0.2cm)
  caption(body)
}

// One finding: what it is about in small capitals, then what it says, on a
// gold rule down its left edge.
#let finding(kicker, body) = block(
  width: 100%,
  inset: (left: 0.9cm, y: 0.2cm),
  stroke: (left: 6pt + gold),
)[
  #text(size: 31pt, fill: gold-dark, tracking: 0.06em, smallcaps(kicker))
  #v(0.1cm)
  #body
]

#let listed(items) = list(tight: false, spacing: 0.5em, marker: text(fill: gold-dark)[▪], ..items)

// The page from the top, as a story: what DPO is beside what ADPO changes,
// what we tested beside how, the main figure across the full width, what it
// means, why the labels fall, and what reproducing the code took.
#let bands(header, section, caption) = {
  header
  v(unit)
  halves(
    section(heads.dpo)[
      #dpo
      #v(0.4cm)
      #block(text(size: 32pt, dpo-rule))
    ],
    section(heads.adpo)[
      #adpo
      #v(0.3cm)
      #box(text(size: 32pt, adpo-rule))
      #v(0.4cm)
      #schematic()
    ],
  )
  v(0.9cm)
  v(1fr)
  halves(
    section(heads.test)[
      #test
      #v(0.2cm)
      #enum(tight: false, spacing: 0.5em, ..claims)
    ],
    section(heads.setup, listed(setup)),
  )
  v(0.9cm)
  v(1fr)
  section(heads.quality, shown(fig-quality, quality-caption, caption))
  v(0.9cm)
  v(1fr)
  section(heads.findings)[
    #grid(
      columns: (1fr, 0.9fr, 1.1fr),
      column-gutter: 1.1cm,
      ..findings.map(((kicker, body)) => finding(kicker, body)),
    )
    #v(-0.2cm)
    #text(size: 44pt, weight: "semibold")[In short: #answer]
  ]
  // The answer closes the results, so it sits closer to them than to the
  // next section.
  v(1.3cm)
  v(1fr)
  halves(
    section(heads.labels, shown(fig-labels, labels-caption, caption)),
    section(heads.confidence)[
      #shown(fig-confidence, confidence-caption, caption)
      #v(0.3cm)
      #confidence
    ],
  )
  v(0.9cm)
  v(1fr)
  section(heads.reproduced, halves(..reproduced))
  v(0.35cm)
  block(width: 100%, breakable: false)[
    #set text(size: 19pt, fill: muted)
    #set par(leading: 0.24em)
    #line(length: 100%, stroke: 1pt + gold)
    #v(-0.2em)
    #text(weight: "semibold")[References]
    #v(0.15cm)
    #thirds(..references.map(entries => grid(row-gutter: 0.13cm, ..entries)))
  ]
}
