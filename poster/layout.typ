// The poster's layout: the palette, the drawn pieces of the storyboard, a
// person, a model, a pair of answers, a stamp, a meter for the margin, and
// the page from top to bottom. poster.typ sets page and type.
//
// Colour says where a label comes from, here and in the figures: blue for a
// person's label, orange for the model's own guess, yellow for the zone in
// which the model is unsure. Everything else is ink on warm paper cards.
// Letters A to F name the storyboard's panels; the numbers 1 to 4 on the
// tabs down the left edge name the four parts of the talk.

#import "content.typ": *

#let ink = rgb("#2b2a33")
#let soft = rgb("#5f5e6b")
#let card = rgb("#f8f2e6")
#let edge = rgb("#dcd3c0")
#let person-ink = rgb("#1f5f8b")
#let person-tint = rgb("#dbe9f3")
#let guess-ink = rgb("#bf4a17")
#let guess-tint = rgb("#f9e0d2")
#let zone = rgb("#f6d77c")
#let holds = rgb("#2f6b2a")

#let sans = "Source Sans 3"

// A0 portrait is 84.1 cm wide: 79.7 cm between the margins. A tab of 2.4 cm
// and a gap of 0.9 cm leave the parts 76.4 cm.
#let margin = 2.2cm
#let gutter = 1.4cm
#let body-size = 30pt
#let small-size = 26pt
#let tab-width = 2.4cm
#let tab-gap = 0.9cm

// ---- the drawn pieces ------------------------------------------------------

// A person: a head on shoulders.
#let person(size: 2cm, fill: person-ink) = box(width: size, height: 1.1 * size, {
  place(top + center, circle(radius: 0.25 * size, fill: fill))
  place(bottom + center, rect(
    width: 0.92 * size,
    height: 0.52 * size,
    radius: (top: 0.42 * size),
    fill: fill,
  ))
})

// The model: a rounded head with two eyes and an antenna.
#let model(size: 2cm, fill: guess-ink) = box(width: size, height: 1.1 * size, {
  place(top + center, dy: 0.06 * size, rect(width: 0.07 * size, height: 0.24 * size, fill: fill))
  place(top + center, circle(radius: 0.085 * size, fill: fill))
  place(bottom + center, rect(width: size, height: 0.8 * size, radius: 0.22 * size, fill: fill))
  place(bottom + center, dx: -0.22 * size, dy: -0.4 * size, circle(radius: 0.1 * size, fill: white))
  place(bottom + center, dx: 0.22 * size, dy: -0.4 * size, circle(radius: 0.1 * size, fill: white))
  place(bottom + center, dy: -0.17 * size, rect(
    width: 0.4 * size,
    height: 0.07 * size,
    radius: 0.03 * size,
    fill: white,
  ))
})

// An arrow to the right, drawn, so that it needs no glyph.
#let arrow(length: 2cm, colour: soft, weight: 5pt) = box(width: length, height: 0.9cm, {
  place(left + horizon, rect(width: length - 0.45cm, height: weight, fill: colour))
  place(right + horizon, polygon(fill: colour, (0cm, 0cm), (0.62cm, 0.4cm), (0cm, 0.8cm)))
})

// The chevron between two panels.
#let chevron = polygon(
  fill: edge.darken(25%),
  (0cm, 0cm),
  (0.55cm, 0cm),
  (1.15cm, 1.1cm),
  (0.55cm, 2.2cm),
  (0cm, 2.2cm),
  (0.6cm, 1.1cm),
)

// A letter on a tile: the name of an answer, A or B.
#let tile(letter, size: 1.25cm, fill: white, colour: ink) = box(
  width: size,
  height: size,
  radius: 0.22 * size,
  fill: fill,
  stroke: 2.5pt + colour,
  align(center + horizon, text(size: 0.62 * size, weight: "bold", fill: colour, letter)),
)

// A pair of answers as a small card: two tiles with lines of text beside
// them. The one picked takes the colour of who picked it.
#let pair(pick: none, colour: person-ink, tint: person-tint, width: 6.4cm) = {
  let answer(letter) = {
    let on = pick == letter
    block(
      width: 100%,
      fill: if on { tint } else { white },
      stroke: if on { 3pt + colour } else { 1.5pt + edge },
      radius: 0.3cm,
      inset: 0.25cm,
      grid(
        columns: (auto, 1fr),
        column-gutter: 0.3cm,
        align: horizon,
        tile(letter, size: 0.95cm, colour: if on { colour } else { soft }),
        stack(
          spacing: 0.22cm,
          rect(width: 100%, height: 0.14cm, fill: edge, radius: 0.07cm),
          rect(width: 70%, height: 0.14cm, fill: edge, radius: 0.07cm),
        ),
      ),
    )
  }
  box(width: width, block(
    width: 100%,
    fill: white,
    stroke: 2pt + edge,
    radius: 0.45cm,
    inset: 0.3cm,
    stack(spacing: 0.25cm, answer("A"), answer("B")),
  ))
}

// A stamp: whose verdict a pair carries. A person's is solid, a guess dashed.
#let stamp(body, colour: person-ink, guess: false, angle: -5deg, size: 30pt) = rotate(
  angle,
  reflow: true,
  box(
    inset: (x: 0.45cm, y: 0.28cm),
    radius: 0.25cm,
    fill: white,
    stroke: (paint: colour, thickness: 4.5pt, dash: if guess { "dashed" } else { "solid" }),
    text(size: size, weight: "bold", fill: colour, tracking: 0.04em, upper(body)),
  ),
)

// A chat bubble; one corner is square, where its speaker stands.
#let bubble(body, fill: white, stroke: 1.5pt + edge, speaker: left) = block(
  width: 100%,
  fill: fill,
  stroke: stroke,
  inset: (x: 0.6cm, y: 0.42cm),
  radius: (
    top-left: 0.6cm,
    top-right: 0.6cm,
    bottom-left: if speaker == left { 0cm } else { 0.6cm },
    bottom-right: if speaker == right { 0cm } else { 0.6cm },
  ),
  body,
)

// The margin as a meter: sure of B, unsure, sure of A, with a pointer at
// `at`, a share of the meter's width, where one is given.
#let meter(at: none, pointer: none, height: 2.2cm, words: true, colour: ink) = {
  let part(fill, body) = block(
    width: 100%,
    height: height,
    fill: fill,
    align(center + horizon, if words { body }),
  )
  if at != none {
    block(width: 100%, height: if pointer == none { 0.75cm } else { 2.2cm }, {
      place(bottom + left, dx: at - 0.4cm, polygon(
        fill: colour,
        (0cm, 0cm),
        (0.8cm, 0cm),
        (0.4cm, 0.6cm),
      ))
      if pointer != none {
        place(bottom + left, dx: at - 4cm, dy: -0.95cm, box(width: 8cm, align(
          center,
          text(weight: "semibold", fill: colour, pointer),
        )))
      }
    })
    v(-0.62em)
  }
  block(width: 100%, radius: 0.5 * height, clip: true, grid(
    columns: (1fr, 1fr, 1fr),
    part(guess-tint, text(fill: guess-ink, weight: "semibold", panels.d.sure-b)),
    part(zone, text(weight: "bold", panels.d.unsure)),
    part(guess-tint, text(fill: guess-ink, weight: "semibold", panels.d.sure-a)),
  ))
}

// ---- the page's building blocks --------------------------------------------

// A panel of the storyboard: its letter, its statement, its picture.
#let panel(letter, head, body) = block(
  width: 100%,
  height: 100%,
  fill: card,
  radius: 0.9cm,
  inset: 0.8cm,
  breakable: false,
)[
  #grid(
    columns: (auto, 1fr),
    column-gutter: 0.5cm,
    align: (top, horizon),
    box(circle(radius: 0.85cm, fill: ink, align(center + horizon, text(
      size: 36pt,
      weight: "bold",
      fill: white,
      letter,
    )))),
    text(size: 36pt, weight: "bold", head),
  )
  #v(0.25cm)
  #body
]

// A row of panels of one height, with a chevron from each to the next.
#let strip(height, columns, ..cells) = {
  let tracks = columns.map(c => (c, gutter)).flatten().slice(0, -1)
  let between = cells.pos().map(c => (c, align(center + horizon, chevron))).flatten().slice(0, -1)
  grid(columns: tracks, rows: height, ..between)
}

// A card of the results: a statement over what shows it.
#let board(head, body, height: auto) = block(
  width: 100%,
  height: height,
  fill: card,
  radius: 0.9cm,
  inset: 0.8cm,
  breakable: false,
)[
  #text(size: 40pt, weight: "bold", head)
  #v(0.2cm)
  #body
]

#let caption(body) = text(size: small-size, fill: soft, body)

// One part of the talk: its number on a tab down the left edge, beside
// everything its speaker presents.
#let part(number, body) = layout(size => {
  let width = size.width - tab-width - tab-gap
  let height = measure(block(width: width, body)).height
  grid(
    columns: (tab-width, width),
    column-gutter: tab-gap,
    block(width: 100%, height: height, fill: ink, radius: 0.6cm, inset: (y: 0.5cm), {
      align(center, text(size: 78pt, weight: "black", fill: white, str(number)))
      v(0.3cm)
      align(center, rotate(-90deg, reflow: true, text(
        size: 28pt,
        weight: "semibold",
        fill: white,
        tracking: 0.08em,
        upper(parts.at(number - 1)),
      )))
    }),
    body,
  )
})

// ---- the six panels --------------------------------------------------------


// Panel A: the three steps of training a chat model, one card each, with
// the last one marked as the step this poster is about.
#let panel-a = panel("A", panels.a.head)[
  #v(1fr)
  #for (index, (doing, learns)) in stages.enumerate() {
    let last = index == stages.len() - 1
    let colour = if last { person-ink } else { soft }
    block(
      width: 100%,
      fill: if last { person-tint } else { white },
      stroke: if last { 3.5pt + person-ink } else { 1.5pt + edge },
      radius: 0.5cm,
      inset: (x: 0.5cm, y: 0.35cm),
      grid(
        columns: (auto, 1fr, auto),
        column-gutter: 0.5cm,
        align: (horizon, horizon, right + horizon),
        box(circle(radius: 0.6cm, fill: colour, align(center + horizon, text(
          size: 28pt,
          weight: "bold",
          fill: white,
          str(index + 1),
        )))),
        stack(
          spacing: 0.15cm,
          text(weight: "bold", fill: if last { person-ink } else { ink }, doing),
          text(size: small-size, fill: soft, learns),
        ),
        if last { stamp(here, size: 22pt, angle: 4deg) } else { [] },
      ),
    )
    if not last {
      v(-0.35cm)
      align(center, text(size: 30pt, fill: edge.darken(25%), sym.arrow.b))
      v(-0.35cm)
    }
  }
  #v(1fr)
  #panels.a.body
]

// Panel B: the example pair, with the person's pick stamped on answer A.
#let panel-b = panel("B", panels.b.head)[
  #v(1fr)
  #set text(size: small-size)
  #grid(
    columns: (1fr, 72%),
    align: (left + bottom, left),
    caption(emph(example.note)),
    bubble(fill: white, stroke: 1.5pt + edge, speaker: right, text(weight: "semibold", example.prompt)),
  )
  #v(0.75cm)
  #box(width: 100%, {
    bubble(fill: person-tint, stroke: 3pt + person-ink, [*A* #h(0.2cm) #example.a])
    place(top + right, dx: 0.3cm, dy: -1.2cm, stamp(panels.b.stamp, size: 24pt))
  })
  #v(0.1cm)
  #bubble([*B* #h(0.2cm) #example.b])
  #v(1fr)
  #set text(size: body-size)
  #panels.b.body
]

#let panel-c = panel("C", panels.c.head)[
  #v(1fr)
  #grid(
    columns: (auto, 1fr),
    column-gutter: 1cm,
    align: (left + horizon, left + horizon),
    box(width: 9.6cm, height: 6.9cm, {
      // The pile behind, blank, and the pair on top with its label.
      for k in range(3) {
        place(top + left, dx: k * 0.7cm, dy: k * 0.6cm, rect(
          width: 6.8cm,
          height: 3.75cm,
          radius: 0.45cm,
          fill: white,
          stroke: 2pt + edge,
        ))
      }
      place(top + left, dx: 2.1cm, dy: 1.8cm, pair(pick: "B", width: 6.8cm))
      place(bottom + right, dx: 0.2cm, stamp(panels.c.stamp, size: 25pt))
    }),
    stack(
      spacing: 0.45cm,
      text(size: 48pt, weight: "black", panels.c.count),
      grid(columns: (auto, auto), column-gutter: 0.4cm, align: horizon, arrow(length: 2.2cm, colour: person-ink), person(
        size: 1.7cm,
      )),
      text(size: 48pt, weight: "black", fill: person-ink, panels.c.cost),
    ),
  )
  #v(1fr)
  #panels.c.body
]

#let panel-d = panel("D", panels.d.head)[
  #v(1fr)
  #align(center, grid(
    columns: (auto, auto, auto),
    column-gutter: 0.6cm,
    align: horizon,
    pair(width: 6.4cm),
    arrow(length: 2cm, colour: guess-ink),
    model(size: 3.2cm),
  ))
  #v(0.2cm)
  #meter(at: 54.4%, pointer: panels.d.mark)
  #v(-0.3cm)
  #grid(
    columns: (1fr, 1fr, 1fr),
    align: (left, center, right),
    caption[← #panels.d.left],
    grid(columns: (1fr, 1fr, 1fr), align: (left, center, right), caption[−γ], caption[0], caption[+γ]),
    caption[#panels.d.right →],
  )
  #v(1fr)
  #panels.d.body
]

#let panel-e = panel("E", panels.e.head)[
  #v(1fr)
  #let way(at, case, icon, colour, guess) = grid(
    columns: (4.4cm, auto, 6cm, 1fr),
    column-gutter: 0.45cm,
    align: (horizon, horizon, center + horizon, left + horizon),
    stack(
      spacing: 0.1cm,
      meter(at: at, height: 0.9cm, words: false, colour: colour),
      align(center, text(size: small-size, weight: "semibold", fill: colour, case.value)),
    ),
    arrow(length: 1.5cm, colour: colour),
    stack(spacing: 0.2cm, align(center, icon), text(size: 25pt, fill: colour, weight: "semibold", case.who)),
    stamp(case.stamp, colour: colour, guess: guess, size: 25pt),
  )
  #way(54.4%, panels.e.ask, person(size: 2.1cm), person-ink, false)
  #v(0.9cm)
  #way(15.6%, panels.e.guess, model(size: 2.1cm), guess-ink, true)
  #v(1fr)
  #panels.e.body
]

#let panel-f = panel("F", panels.f.head)[
  #v(1fr)
  #{
    set text(size: 28pt)
    let who(by-person) = if by-person {
      grid(columns: (auto, auto), column-gutter: 0.3cm, align: horizon, person(size: 1.05cm), text(
        fill: person-ink,
        weight: "semibold",
        panels.f.person,
      ))
    } else {
      grid(columns: (auto, auto), column-gutter: 0.3cm, align: horizon, model(size: 1.05cm), text(
        fill: guess-ink,
        weight: "semibold",
        panels.f.model,
      ))
    }
    let chip(body, fill) = box(fill: fill, radius: 0.25cm, inset: (x: 0.3cm, y: 0.14cm), body)
    table(
      columns: (auto, auto, auto, auto, auto),
      align: (center + horizon, right + horizon, center + horizon, left + horizon, left + horizon),
      inset: (x: 0.22cm, y: 0.33cm),
      stroke: (x, y) => if y > 0 { (top: 1.5pt + edge) },
      fill: (x, y) => if y == 4 { guess-tint } else if y > 0 { white },
      ..panels.f.columns.map(c => text(size: 24pt, fill: soft, weight: "semibold", c)),
      ..panels
        .f
        .rows
        .map(((n, m, unsure, trained, by-person)) => (
          text(weight: "bold", n),
          text(weight: "semibold", m),
          if unsure { chip(text(weight: "semibold", panels.f.yes), zone) } else { panels.f.no },
          trained,
          who(by-person),
        ))
        .flatten(),
    )
  }
  #v(1fr)
  #panels.f.body
]

// ---- the page --------------------------------------------------------------

// Both rows of panels share their columns, so that A stands over D, B over
// E and C over F, all three equally wide.
#let panel-columns = (1fr, 1fr, 1fr)

#let storyboard(header) = {
  header
  v(0.55cm)
  // The answer comes first, white on ink, the one dark band of the page.
  block(width: 100%, fill: ink, radius: 0.9cm, inset: (x: 1cm, y: 0.75cm), align(center, text(
    size: 50pt,
    weight: "bold",
    fill: white,
    answer,
  )))
  v(0.5cm)
  v(1fr)
  part(1, strip(17.4cm, panel-columns, panel-a, panel-b, panel-c))
  v(0.5cm)
  v(1fr)
  part(2)[
    #strip(18.5cm, panel-columns, panel-d, panel-e, panel-f)
    #v(0.5cm)
    #block(width: 100%, stroke: 2.5pt + edge, radius: 0.9cm, inset: 0.7cm, grid(
      columns: (1fr, 1fr, 2.15fr),
      column-gutter: 1cm,
      ..(..claims, setup).map(entry => [
        #text(size: 32pt, weight: "bold", entry.at(0))
        #v(-0.25cm)
        #entry.at(1)
        #if entry.len() > 2 [
          #v(-0.2cm)
          #text(fill: soft, weight: "semibold", entry.at(2))
        ]
      ]),
    ))
  ]
  v(0.5cm)
  v(1fr)
  part(3, board(result.head)[
    #image(fig-answer, width: 100%)
    #v(-0.1cm)
    #caption(result.caption)
  ])
  v(0.5cm)
  v(1fr)
  part(4, grid(
    columns: (1fr, 1fr),
    column-gutter: gutter,
    rows: 20.2cm,
    ..(
      (gain, fig-gain),
      (twist, fig-twist),
    ).map(((words, figure)) => board(height: 100%, words.head)[
      #image(figure, width: 100%)
      #v(-0.1cm)
      #caption(words.caption)
      #v(0.45cm)
      #v(1fr)
      // A verdict on one of the claims, marked as the figure marks Claim 1's.
      #if "verdict" in words {
        box(fill: guess-tint, radius: 0.3cm, outset: (y: 0.15cm), inset: (x: 0.3cm), text(
          weight: "bold",
          fill: guess-ink,
          words.verdict,
        ))
        h(0.3cm)
      }#words.body
    ]),
  ))
  v(0.5cm)
  v(1fr)
  grid(
    columns: (auto, 0.85fr, 1.15fr),
    column-gutter: 1cm,
    text(size: 32pt, weight: "bold", reproduced.head),
    ..reproduced.items.map(item => text(size: 28pt, item)),
  )
  v(0.3cm)
  block(width: 100%, breakable: false)[
    #set text(size: 19pt, fill: soft)
    #set par(leading: 0.34em)
    #line(length: 100%, stroke: 1.5pt + edge)
    #v(-0.2em)
    #text(weight: "semibold")[References]
    #v(0.1cm)
    #grid(
      columns: (1fr, 1fr, 1fr),
      column-gutter: gutter,
      ..references.map(entries => grid(row-gutter: 0.24cm, ..entries)),
    )
  ]
}
