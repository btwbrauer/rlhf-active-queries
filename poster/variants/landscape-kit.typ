// What the landscape drafts share: the palette of the CV, navy and gold, the
// schematic of ADPO's decision, and the three columns. Each draft passes in
// how a section, a verdict and a caption look, and sets page and title itself.

#import "content.typ": *

#let navy = rgb("#1a2b3c")
#let gold = rgb("#b99b59")
#let gold-dark = rgb("#9a7424")
#let steel = rgb("#2a6496")
#let burgundy = rgb("#8c2f39")
#let muted = rgb("#5a6068")
#let tint = rgb("#f4efe3")
#let rule = rgb("#d8d3c7")

#let serif = "Libertinus Serif"
#let sans = "Source Sans 3"

// A0 landscape, and the widths the figures are drawn for: 30.5 cm and 50.8 cm.
#let margin = 2.2cm
#let side = 30.5cm
#let gutter = 1.35cm

// The decision, drawn: the margin m on one axis, the band |m| ≤ γ in gold.
#let schematic(ink: navy, axis: muted, label-size: 24pt) = {
  set text(size: label-size, fill: ink)
  let cell(fill, body) = block(
    width: 100%,
    height: 3.6cm,
    fill: fill,
    inset: 0.4cm,
    align(center + horizon, body),
  )
  grid(
    columns: (1fr, 1.1fr, 1fr),
    cell(steel.lighten(82%), text(fill: navy)[train on the pseudo-label \ $"sign"(m) = -1$]),
    cell(gold.lighten(55%), text(fill: navy)[*$abs(m) <= gamma$: query* \ train as DPO]),
    cell(steel.lighten(82%), text(fill: navy)[train on the pseudo-label \ $"sign"(m) = +1$]),
  )
  v(-0.35cm)
  grid(
    columns: (1fr, 1.1fr, 1fr),
    align: (left, center, right),
    text(size: label-size * 0.9, fill: axis)[$m arrow.l$ sure of $y^2$],
    grid(
      columns: (1fr, 1fr),
      align: (left, right),
      text(size: label-size * 0.9, fill: axis)[$-gamma$],
      text(size: label-size * 0.9, fill: axis)[$+gamma$],
    ),
    text(size: label-size * 0.9, fill: axis)[sure of $y^1 arrow.r m$],
  )
}

// The parts of each column, for a draft to arrange: question and method,
// the evidence, the answer.
#let spread(..parts) = parts.pos().join(v(1fr))
#let shown(path, body, caption, gap: 0.4cm) = {
  image(path, width: 100%)
  v(-gap)
  caption(body)
}
#let left-parts(section, schematic-args: (:)) = (
  section(heads.claim, claim),
  section(heads.claims, enum(tight: false, spacing: 0.55em, claim-1, claim-2)),
  section(heads.decides)[
    #decides
    #v(0.3cm)
    #schematic(..schematic-args)
  ],
  section(heads.setup, setup),
  section(heads.trainer, trainer),
)
#let centre-parts(section, verdict, caption) = (
  grid(
    columns: (1.25fr, 1fr),
    column-gutter: gutter,
    verdict(verdict-1-head, verdict-1), verdict(verdict-2-head, verdict-2),
  ),
  section(heads.quality, shown(fig-quality-poster, quality-poster-caption, caption)),
  section(heads.benchmarks, shown(fig-panels, panels-caption, caption)),
)
#let right-parts(section, caption) = (
  section(heads.labels, shown(fig-labels-poster, labels-caption, caption)),
  section(heads.confidence)[
    #shown(fig-confidence, confidence-caption, caption)
    #v(0.2cm)
    #confidence
  ],
  section(heads.authors-code, authors-code),
)

// The three columns under a header across them all. They fill the page's
// height, the room left over spread between their sections, so all three end
// on one line.
#let columns(header, section, verdict, caption, below-header: 1cm) = grid(
  columns: (side, 1fr, side),
  rows: (auto, below-header, 1fr),
  column-gutter: gutter,
  grid.cell(colspan: 3, header),
  grid.cell(colspan: 3, []),
  spread(..left-parts(section)),
  spread(..centre-parts(section, verdict, caption)),
  spread(..right-parts(section, caption)),
)
