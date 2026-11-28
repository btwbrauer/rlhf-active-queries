// The poster's layout: the palette, navy and gold, the schematic of ADPO's
// decision, and the bands of the A0 portrait page. poster.typ passes in how a
// section, a verdict and a caption look, and sets page and title itself.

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

// A0 portrait, 84.1 by 118.9 cm, and the widths the figures are drawn for:
// the page's 79.7 cm between the margins, or one of its two columns, 39.2 cm.
#let margin = 2.2cm
#let gutter = 1.3cm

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

// The figures, each with its caption under it.
#let shown(path, body, caption, gap: 0.4cm) = {
  image(path, width: 100%)
  v(-gap)
  caption(body)
}

// Two columns side by side, the parts of each stacked.
#let pair(left, right, spacing: 0.9cm) = grid(
  columns: (1fr, 1fr),
  column-gutter: gutter,
  stack(spacing: spacing, ..left), stack(spacing: spacing, ..right),
)

// The page from the top: the question and the method beside the verdicts, the
// evidence across the full width, what explains it, and what we found on the
// way. The room left over goes between the bands.
#let bands(header, section, verdict, caption, below-header: 1cm) = {
  header
  v(below-header)
  pair(
    (
      section(heads.claim, claim),
      section(heads.claims, enum(tight: false, spacing: 0.55em, claim-1, claim-2)),
      section(heads.decides)[
        #decides
        #v(0.3cm)
        #schematic()
      ],
    ),
    (
      v(0.4cm),
      verdict(verdict-1-head, verdict-1),
      verdict(verdict-2-head, verdict-2),
      section(heads.setup, setup),
    ),
  )
  v(1fr)
  section(heads.quality, shown(fig-quality, quality-caption, caption))
  v(1fr)
  section(heads.benchmarks, shown(fig-panels, panels-caption, caption))
  v(1fr)
  pair(
    (
      section(heads.confidence)[
        #shown(fig-confidence, confidence-caption, caption)
        #v(0.2cm)
        #confidence
      ],
    ),
    (section(heads.labels, shown(fig-labels, labels-caption, caption)),),
  )
  v(1fr)
  pair((section(heads.trainer, trainer),), (section(heads.authors-code, authors-code),))
}
