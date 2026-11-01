// The poster for the session on 15 December 2026, A0 portrait.
// Build it with `just poster`: the figures come from results/ first.
// Grey italic text marks a placeholder, for the group to replace.

#let ink = rgb("#0b0b0b")
#let muted = rgb("#52514e")
#let accent = rgb("#2a78d6")
#let rule = rgb("#d9d8d3")

#set page(paper: "a0", margin: 3cm, fill: rgb("#fcfcfb"))
#set text(font: "New Computer Modern", size: 32pt, fill: ink, lang: "en")
#set par(justify: true, leading: 0.65em)

#let panel(title, body) = block(
  width: 100%,
  inset: 1.2cm,
  radius: 0.5cm,
  fill: white,
  stroke: 2pt + rule,
  breakable: false,
)[
  #par(justify: false, text(size: 46pt, weight: "bold", fill: accent, hyphenate: false)[#title])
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

#v(1.5cm)

#grid(
  columns: (1fr, 1fr, 1fr),
  column-gutter: 2cm,
  row-gutter: 2cm,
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
        of the same size.
    ],
    panel[Setup][
      `Qwen2.5-1.5B-ultrachat200k` (Qwen2.5-1.5B after SFT on UltraChat) with
      LoRA, rank 64 and α 16 as in the paper's appendix C, on the 60,112 pairs
      of UltraFeedback that fit 1,024 tokens; $beta$ 0.1, one epoch, effective
      batch 64, learning rate 1e-5. Three seeds per arm.

      One RTX 3090, 8.3 hours a run, 124.5 GPU-hours for the 15 runs.
      Benchmarks through lm-evaluation-harness with the paper's settings.
    ],
    panel[One trainer for every arm][
      ADPO is a subclass of TRL's `DPOTrainer` that replaces one method,
      `_compute_loss`; without $gamma$ it is exactly DPO, which a test checks
      against TRL's own loss. The loss itself is held to a transcription of
      the authors' fourteen lines, bit for bit. DPO, ADPO, the ablation and
      the random subsets share every line but a branch, so a difference
      between arms cannot come from two implementations.
    ],
  ),
  stack(
    spacing: 2cm,
    panel[Labels queried][
      #image("/figures/label-budget.svg", width: 100%)
      DPO queried all 60,112 pairs. ADPO queried 36,661 at $gamma$ 1.5, 61 %,
      21,811 at $gamma$ 1.0, 36 %, and 13,002 at $gamma$ 0.5, 22 %; ADPO
      without pseudo-labels 52,065, 87 %.
    ],
    panel[Benchmarks][
      #image("/figures/benchmarks.svg", width: 100%)
      ARC-Challenge with 25 examples in the prompt, HellaSwag with 10,
      TruthfulQA with none. Three seeds per arm, the mean with one standard
      error; the two grey marks are the start and the authors' own DPO
      checkpoint.
    ],
    panel[Quality against the labels it cost][
      #image("/figures/quality-labels.svg", width: 100%)
      Points above DPO against the labels an arm queried. The bars are the
      95 % interval of a bootstrap paired by seed and question, the hollow
      marks single seeds, the dashed line the starting model.
    ],
  ),
  stack(
    spacing: 2cm,
    panel[What reproduces][
      Validated. The quality, not the label count: ADPO at $gamma$ 1.5
      averages 58.80 against DPO's 57.26, on all three benchmarks and on all
      three seeds, but it queried 61 % of the labels, not at most half. One
      threshold lower, at $gamma$ 1.0, it queried 36 % and led by 1.69 points.

      Refuted for the selection. ADPO without pseudo-labels scores 57.23,
      DPO's own 57.26, while querying 87 % of the labels; DPO on 52,075
      random pairs, the ablation's own label count, scores 57.10.
      Pseudo-labels: 1.57 points. Choice of pairs: 0.07.
    ],
    panel[What the threshold buys][
      From $gamma$ 1.5 to 1.0 to 0.5 the labels fall 36,661, 21,811, 13,002,
      and the average goes 58.80, 58.95, 57.51: the same shape as the paper's
      appendix D.2, with a floor. At $gamma$ 0.5 the model loses 1.62 points
      on TruthfulQA, where ADPO's lead lives. One seed per threshold.
    ],
    panel[What we found in the authors' code][
      The README's command passes `--Gamma=1.3`, which the alignment handbook's
      parser drops without a word, so it trains with $gamma = 2.0$. Paper,
      README and recipes also disagree on $beta$, the schedule, the epochs and
      dropout, and the query counts the paper reports cannot be produced by
      the released code: the counter is computed and then dropped.
    ],
    panel[One number we would not hide][
      On the 2,000 held-out pairs ADPO orders 68.1 % right, DPO 70.2 %, the
      random subset 69.9 %: the arm that gains most on the benchmarks orders
      held-out preferences worst. Scores and preference accuracy are two
      measurements, and the paper reports only the first.
    ],
    panel[Code and data][
      `github.com/btwbrauer/rlhf-active-queries`, private while the course
      runs. One YAML file per run, one JSON file per run in `results/` with
      its settings, commit, curves and every question's score, so each figure
      here traces back to the run that produced it.
    ],
  ),
)
