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
#let unit = 1.45cm

#let halves(left, right) = grid(columns: (1fr, 1fr), column-gutter: gutter, left, right)
#let thirds(..cells) = grid(columns: (1fr, 1fr, 1fr), column-gutter: gutter, ..cells)

// The decision, drawn: the margin m on one axis, the band |m| ≤ γ in gold.
#let schematic(label-size: 26pt) = {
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
    cell(steel.lighten(82%))[sure: train on its own guess \ $"sign"(m) = -1$],
    cell(gold.lighten(55%))[*$abs(m) <= gamma$: unsure* \ ask for the label],
    cell(steel.lighten(82%))[sure: train on its own guess \ $"sign"(m) = +1$],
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

#let stat(kicker, number, body) = block(
  width: 100%,
  inset: (left: 0.9cm, y: 0.2cm),
  stroke: (left: 6pt + gold),
)[
  #set par(justify: false)
  #stack(
    dir: ttb,
    spacing: 0.7cm,
    text(size: 26pt, fill: muted, tracking: 0.06em, smallcaps(kicker)),
    text(
      size: 96pt,
      weight: "bold",
      fill: gold-dark,
      top-edge: "cap-height",
      bottom-edge: "baseline",
      number,
    ),
    body,
  )
]

#let listed(items) = list(tight: false, spacing: 0.5em, marker: text(fill: gold-dark)[▪], ..items)

// The page from the top: the answer and its three numbers, the idea beside
// what we tested, the main figure across the full width, then why the labels
// fall, and a closing band of what we found along the way.
#let bands(header, section, caption) = {
  header
  v(unit)
  block(width: 100%, text(size: 46pt, weight: "semibold", answer))
  v(unit)
  thirds(..stats.map(((kicker, number, body)) => stat(kicker, number, body)))
  v(1fr)
  halves(
    section(heads.idea)[
      #idea
      #v(0.4cm)
      #schematic()
      #v(0.3cm)
      #text(size: 26pt, fill: muted, rule)
    ],
    section(heads.claims)[
      #enum(tight: false, spacing: 0.5em, ..claims)
      #v(0.2cm)
      #listed(setup)
    ],
  )
  v(1fr)
  section(heads.quality, shown(fig-quality, quality-caption, caption))
  v(1fr)
  halves(
    section(heads.labels, shown(fig-labels, labels-caption, caption)),
    section(heads.confidence)[
      #shown(fig-confidence, confidence-caption, caption)
      #v(0.3cm)
      #confidence
    ],
  )
  v(1fr)
  section(heads.found, thirds(..found))
}
