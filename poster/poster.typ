// The poster for the session on 15 December 2026, A0 portrait.
// Build it with `just poster`: the figures come from results/ first.
// A storyboard on white paper: warm cards, ink for text, blue for a person's
// label and orange for the model's own guess, Source Sans 3 throughout. The
// words are in content.typ, the drawn pieces and the page in layout.typ.

#import "layout.typ": *

#set page(paper: "a0", margin: (rest: margin, bottom: 1.25cm))
#set text(font: sans, size: body-size, fill: ink, lang: "en", number-type: "lining")
#set par(justify: false, leading: 0.5em, spacing: 0.75em)
#show raw: set text(font: "DejaVu Sans Mono")

// The logo and the QR code hang beside the title; all three share one top line.
#let header = {
  set text(top-edge: "cap-height")
  let side = 11.5cm
  grid(
    columns: (side, 1fr, side),
    column-gutter: gutter,
    align: (left + top, center + top, right + top),
    image("uzh-logo.svg", width: side),
    [
      #text(size: 112pt, weight: "black", title)
      #v(0.15em)
      #text(size: 34pt, subtitle)
      #v(-0.1em)
      #text(size: 38pt, weight: "semibold")[#authors.join[ · ]]
      #v(-0.2em)
      #text(size: 30pt, fill: soft, affiliation)
    ],
    stack(
      dir: ttb,
      spacing: 0.35cm,
      align(right, image("qr-repo.svg", width: 7.2cm)),
      align(right, text(size: 24pt, fill: soft, qr-label)),
      // Broken after the owner, so the address never splits inside a name.
      align(right, text(size: 24pt, fill: soft, raw(address.replace("/rlhf", "/\nrlhf")))),
    ),
  )
}

#storyboard(header)
