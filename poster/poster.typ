// The poster for the session on 15 December 2026, A0 portrait.
// Build it with `just poster`: the figures come from results/ first.
// Grey italic text is a placeholder for the group to replace.

#let ink = rgb("#0b0b0b")
#let muted = rgb("#52514e")
#let accent = rgb("#2a78d6")
#let rule = rgb("#d9d8d3")

#set page(paper: "a0", margin: 3cm, fill: rgb("#fcfcfb"))
#set text(font: "New Computer Modern", size: 34pt, fill: ink, lang: "en")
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
  #par(justify: false, text(size: 50pt, weight: "bold", fill: accent, hyphenate: false)[#title])
  #v(0.3em)
  #body
]

#block(width: 100%, inset: (bottom: 1.5cm), stroke: (bottom: 5pt + accent))[
  #text(size: 110pt, weight: "bold")[Fewer labels, same quality?]
  #v(0.3em)
  #text(size: 50pt)[
    Reproducing _Reinforcement Learning from Human Feedback with Active Queries_
    (Ji, He & Gu, 2024)
  ]
  #v(0.5em)
  #text(size: 38pt, fill: muted)[
    Simon Klipp · Tim Schmid · Timon Leupp · Björn Brauer ·
    Reinforcement Learning, University of Zurich, autumn 2026
  ]
]

#v(2cm)

#grid(
  columns: (1fr, 1.35fr, 1fr),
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
      + ADPO reaches DPO's quality with at most half of the labels.
      + What saves the labels is the pseudo-labels, not the choice of queries.
        The paper credits the choice, its own ablations point to the
        pseudo-labels, and it never compares ADPO with DPO on a random subset
        of the same size. We run that baseline.
    ],
    panel[Setup][
      Qwen2.5-1.5B after SFT on UltraChat, LoRA, one epoch on 60,112
      UltraFeedback pairs, one RTX 3090, 7 to 9 hours a run, three seeds for
      every arm but the smallest $gamma$. The smoke tests:
      Qwen2.5-0.5B-Instruct on 1,000 pairs, about 4 minutes of training per
      run.
    ],
  ),
  stack(
    spacing: 2cm,
    panel[Labels queried][
      #image("/figures/label-budget.svg", width: 100%)
      ADPO asks for fewer labels the smaller $gamma$: 61 % of the pairs at
      1.5, 36 % at 1.0, 22 % at 0.5. The rate falls as training proceeds.
    ],
    panel[Benchmarks][
      #image("/figures/benchmarks.svg", width: 100%)
      ARC-Challenge, HellaSwag and TruthfulQA through lm-evaluation-harness,
      with the paper's settings. ADPO at $gamma = 1.0$ leads DPO on all three.
    ],
    panel[What the labels do][
      On held-out pairs the mean reward margin grows from 0.52 for DPO to 1.40
      at $gamma = 1.5$, 2.46 at 1.0 and 4.36 at 0.5, while the share of pairs
      inside $gamma$ falls from 0.81 to 0.41, 0.17 and 0.04. Held-out
      preference accuracy falls from 0.700 to 0.679, 0.640 and 0.593: training
      on its own predictions widens the margins on pairs it never saw, so it
      asks less, and the benchmarks rise anyway.
    ],
  ),
  stack(
    spacing: 2cm,
    panel[What reproduces][
      + *Fewer labels, same quality.* At $gamma = 1.5$ ADPO queries 61 % of
        the labels and beats DPO by 1.42, 0.54 and 2.65 points, so the claim
        fails on its threshold alone. At $gamma = 1.0$ it queries 36 % and
        still beats DPO by 1.99, 0.89 and 1.99 points: the claim holds one
        threshold lower.
      + *Pseudo-labels, not the queries.* Without pseudo-labels ADPO queries
        87 % and scores within 0.03 points of DPO. It beats DPO on a random
        subset of its size by 0.09, 0.12 and 0.24 points, of which only
        TruthfulQA's interval excludes zero: the claim fails narrowly.
    ],
    panel[What we found in the authors' code][
      The README's command passes `--Gamma=1.3`, which the alignment handbook's
      parser drops without a word, so it trains with $gamma = 2.0$. Paper,
      README and recipes also disagree on $beta$, the schedule, the epochs and
      dropout.
    ],
    panel[The random baseline][
      DPO on a random subset of the same size falls behind DPO at every size
      we ran: by 0.25 points at 22,124 pairs, 0.18 at 37,285 and 0.16 at
      52,951. At 36 % the interval excludes zero, so the labels ADPO saves at
      $gamma = 1.0$ are not what random labels replace.
    ],
  ),
)

#v(2cm)

#block(width: 100%, inset: 1.2cm, radius: 0.5cm, fill: white, stroke: 2pt + rule)[
  #par(justify: false, text(size: 50pt, weight: "bold", fill: accent, hyphenate: false)[Takeaway])
  #v(0.3em)
  ADPO's saving is real at $gamma = 1.0$: 36 % of the labels, and it beats
  DPO on all three benchmarks. What carries the lead is the pseudo-labels, not
  the choice of queries: without them ADPO is DPO, and the query rule adds a
  quarter of a point on TruthfulQA. A random 36 % falls behind DPO, so the
  saving is not what random sampling would give.
]
