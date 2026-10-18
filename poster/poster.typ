// The poster for the session on 15 December 2026, A0 portrait.
// Build it with `just poster`: the figures come from results/ first.
// Grey italic text is a placeholder for the group to replace.

#let ink = rgb("#0b0b0b")
#let muted = rgb("#52514e")
#let accent = rgb("#2a78d6")
#let rule = rgb("#d9d8d3")

#set page(paper: "a0", margin: 3cm, fill: rgb("#fcfcfb"))
#set text(font: "New Computer Modern", size: 30pt, fill: ink, lang: "en")
#set par(justify: true, leading: 0.65em)

#let todo(body) = text(fill: muted, style: "italic")[#body]

#let panel(title, body) = block(
  width: 100%,
  inset: 1.2cm,
  radius: 0.5cm,
  fill: white,
  stroke: 2pt + rule,
  breakable: false,
)[
  #par(justify: false, text(size: 44pt, weight: "bold", fill: accent, hyphenate: false)[#title])
  #v(0.3em)
  #body
]

#block(width: 100%, inset: (bottom: 1.5cm), stroke: (bottom: 5pt + accent))[
  #text(size: 100pt, weight: "bold")[Fewer labels, same quality?]
  #v(0.3em)
  #text(size: 50pt)[
    Reproducing _Reinforcement Learning from Human Feedback with Active Queries_
    (Ji, He & Gu, 2024)
  ]
  #v(0.5em)
  #text(size: 36pt, fill: muted)[
    Simon Klipp · Tim Schmid · Timon Leupp · Björn Brauer ·
    Reinforcement Learning, University of Zurich, autumn 2026
  ]
]

#v(2cm)

#grid(
  columns: (1fr, 1fr, 1fr),
  column-gutter: 2cm,
  stack(
    spacing: 2cm,
    panel[The claim][
      ADPO trains a language model like DPO, but asks for a human preference
      label only where the model is unsure which of two answers is better, and
      trains on its own judgement everywhere else. The paper reports DPO's
      quality with at most half of the labels.
    ],
    panel[How ADPO decides][
      For a prompt $x$ and two answers, the policy's implicit reward margin is
      $ m = r_theta (x, y^1) - r_theta (x, y^2), quad
        r_theta = beta log pi_theta / pi_"ref". $
      If $abs(m) <= gamma$, the model is unsure: the label is queried and the
      pair trains as in DPO. Otherwise the pair trains on the pseudo-label
      $"sign"(m)$, and no human is asked.
    ],
    panel[Claims we test][
      #todo[Draft, to be agreed with the TA.]
      + ADPO matches DPO with at most half of the labels.
      + Training on pseudo-labels matters: without them, ADPO falls back to DPO's level.
      + The threshold $gamma$ trades labels for quality.
      + Beyond the paper: is choosing the labels actively better than choosing as many at random?
    ],
  ),
  stack(
    spacing: 2cm,
    panel[Labels queried][
      #image("/figures/label-budget.svg", width: 100%)
      #todo[What the curves show.]
    ],
    panel[Benchmarks][
      #image("/figures/benchmarks.svg", width: 100%)
      #todo[ARC-Challenge, HellaSwag and TruthfulQA with the paper's settings, through lm-evaluation-harness.]
    ],
  ),
  stack(
    spacing: 2cm,
    panel[What reproduces][
      #todo[The answer to each claim, with its numbers and their spread over seeds.]
    ],
    panel[What we found in the authors' code][
      The README's command passes `--Gamma=1.3`, which the alignment handbook's
      parser drops without a word, so it trains with $gamma = 2.0$. Paper,
      README and recipes also disagree on $beta$, the schedule, the epochs and
      dropout.
    ],
    panel[Setup][
      #todo[Model, data, hardware and runtime. The smoke tests: Qwen2.5-0.5B-Instruct on 1000 pairs of UltraFeedback, one RTX 3090, about 4 minutes of training per run.]
    ],
  ),
)
