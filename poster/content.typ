// The poster's text and its figures, for layout.typ to arrange and
// poster.typ to style. Change wording here. A poster is read in passing: the
// answer first, three numbers, one main figure, and the details in the report
// behind the QR code. Every number here is in `just numbers` and the report.

#let title = [Fewer labels, same quality?]
#let subtitle = [
  Reproducing _Reinforcement Learning from Human Feedback with Active Queries_
  (Ji, He & Gu, 2024)
]
#let authors = ([Björn Brauer], [Simon Klipp], [Tim Schmid], [Timon Leupp])
#let affiliation = [Reinforcement Learning, University of Zurich, autumn 2026]
#let address = "github.com/btwbrauer/rlhf-active-queries"

// Broken for sense, not by the measure.
#let answer = [
  Yes, but only below the paper's threshold, \
  and mostly thanks to the pseudo-labels, not to which labels it asks for.
]

// The three numbers of the answer: the claim each belongs to, the figure,
// then what it means.
#let stats = (
  (
    [Claim 1, at the paper's $gamma$],
    [61 %],
    [of the labels ADPO asks for at $gamma$ 1.5, where the claim allows 50 %.
      It still beats DPO on all three benchmarks.],
  ),
  (
    [Claim 1, one threshold lower],
    [36 %],
    [at $gamma$ 1.0, and it beats DPO by 1.6 points. A random 36 % of the
      labels falls behind DPO.],
  ),
  (
    [Claim 2, the query rule alone],
    [+0.13],
    [points on one benchmark is all the choice of queries adds. The
      pseudo-labels add 1.6.],
  ),
)

#let idea = [
  DPO learns from pairs of answers, one labelled the better. ADPO asks for
  that label only where the model is unsure, and trains on its own guess
  everywhere else.
]
#let rule = [
  $m = r_theta (x, y^1) - r_theta (x, y^2)$ is the model's implicit reward
  margin, $r_theta = beta log pi_theta \/ pi_"ref"$.
]

#let claims = (
  [ADPO reaches DPO's quality with at most half of the labels.],
  [What saves the labels is the pseudo-labels, not the choice of queries.],
)
#let setup = (
  [Qwen2.5-1.5B with LoRA, 60,112 pairs of UltraFeedback],
  [ARC, HellaSwag and TruthfulQA, as in the paper],
  [3 seeds per arm, 22 runs on one RTX 3090],
  [new: DPO on a random subset of the same size, the baseline the paper
    never ran],
)

#let quality-caption = [
  The average of the three benchmarks, in points above DPO. Bars: 95 %
  interval of a bootstrap over seeds and questions; circles: single seeds.
  Shaded: the paper's claim.
]

#let labels-caption = [
  Labels asked for over one epoch, seed 1. ADPO stops asking as its margins
  grow; DPO counts every pair it trains on.
]

#let confidence-caption = [
  Held-out pairs at the end of training, the mean over an arm's seeds.
]
#let confidence = [
  Pseudo-labels widen the margins even on pairs the model never saw: more
  pairs look sure, fewer are asked, and agreement with the held-out labels
  falls from 70 % to 59 %. The model stops asking because it grows bolder,
  not wiser. Yet the benchmarks rise; why is the open question.
]

#let found = (
  [The README's `--Gamma=1.3` is dropped without a word: the code trains
    with $gamma$ 2.0.],
  [The released code cannot count its queries; we added the counter.],
  [Code, configurations and all 22 run records are public: scan the QR
    code.],
)

#let heads = (
  idea: [The promise],
  claims: [Our test],
  quality: [ADPO beats DPO, and random labels too],
  labels: [How the labels fall],
  confidence: [Plot twist: more confident, not more right],
  found: [Along the way],
)
#let qr-label = [Report, code and all 22 runs]

#let fig-quality = "/figures/poster-quality.svg"
#let fig-labels = "/figures/poster-labels.svg"
#let fig-confidence = "/figures/poster-confidence.svg"
