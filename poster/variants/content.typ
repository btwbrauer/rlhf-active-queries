// The poster's text, word for word as in poster/poster.typ, for the design
// variants beside this file to lay out. Change wording there, not here: these
// are drafts of the look, and only the chosen one replaces poster.typ.

#let title = [Fewer labels, same quality?]
#let subtitle = [
  Reproducing _Reinforcement Learning from Human Feedback with Active Queries_
  (Ji, He & Gu, 2024)
]
#let authors = ([Björn Brauer], [Simon Klipp], [Tim Schmid], [Timon Leupp])
#let affiliation = [Reinforcement Learning, University of Zurich, autumn 2026]

#let claim = [
  ADPO trains a language model like DPO, but asks for a human preference
  label only where the model is unsure which of two answers is better, and
  trains on its own judgement everywhere else. The paper reports DPO's
  quality with at most half of the labels.
]

#let decides = [
  For a prompt $x$ and two answers, the policy's implicit reward margin is
  $ m = r_theta (x, y^1) - r_theta (x, y^2), quad
    r_theta = beta log pi_theta / pi_"ref". $
  If $abs(m) <= gamma$, the model is unsure: the label is queried and the
  pair trains as in DPO. Otherwise the pair trains on the pseudo-label
  $"sign"(m)$, and no human is asked.
]

#let claim-1 = [ADPO reaches DPO's quality with at most half of the labels.]
#let claim-2 = [
  What saves the labels is the pseudo-labels, not the choice of queries.
  The paper credits the choice, its own ablations point to the
  pseudo-labels, and it never compares ADPO with DPO on a random subset
  of the same size.
]

#let setup = [
  `Qwen2.5-1.5B-ultrachat200k` (Qwen2.5-1.5B after SFT on UltraChat) with
  LoRA, rank 64 and α 16 as in the paper's appendix C, on the 60,112 pairs
  of UltraFeedback that fit 1,024 tokens, whose labels are GPT-4’s ratings;
  $beta$ 0.1, one epoch, effective batch 64, learning rate 1e-5. Three seeds
  per arm, $gamma$ 0.5 on one.

  One RTX 3090, about nine hours a run with its benchmarks.
  Benchmarks through lm-evaluation-harness with the paper's settings.
]

#let trainer = [
  ADPO is a subclass of TRL's `DPOTrainer` that replaces one method,
  `_compute_loss`; without $gamma$ it is exactly DPO, which a test checks
  against TRL's own loss. The loss itself is held to a transcription of
  the authors' fourteen lines, bit for bit. DPO, ADPO, the ablation and
  the random subsets share every line but a branch, so a difference
  between arms cannot come from two implementations.
]

#let labels-caption = [
  DPO queried all 60,112 pairs. ADPO queried 36,661 at $gamma$ 1.5, 61 %,
  21,726 at $gamma$ 1.0, 36 %, and 13,002 at $gamma$ 0.5, 22 %; ADPO
  without pseudo-labels 52,065, 87 %.
]

#let benchmarks-caption = [
  ARC-Challenge with 25 examples in the prompt, HellaSwag with 10,
  TruthfulQA with none. The mean over an arm's seeds with one standard
  error; the two grey marks are the starting model and the same start after
  full DPO, as its author published it.
]

#let quality-caption = [
  Points above DPO against the labels an arm queried. The bars are the
  95 % interval of a bootstrap paired by seed and question, the hollow
  marks single seeds, the dashed line the starting model.
]

#let verdict-1-head = [Claim 1 fails at the paper's threshold and holds below it.]
#let verdict-1 = [
  At $gamma$
  1.5 ADPO beats DPO on all three benchmarks over three seeds, by 1.42, 0.54
  and 2.65 points, but queries 61 % of the labels. At $gamma$ 1.0 it queries
  36 % and beats DPO on all three, by 1.99, 0.89 and 1.99 points; at $gamma$
  0.5, with 22 % on one seed, on HellaSwag only. DPO on a random 61 % of the
  pairs scores like DPO, but a random 36 % falls 0.29 points behind it
  [−0.52, −0.08]: at $gamma$ 1.0 the saving is ADPO's own.
]
#let verdict-2-head = [Claim 2 fails narrowly, by our own rule.]
#let verdict-2 = [
  Without pseudo-labels ADPO beats
  DPO on a random subset of its size on HellaSwag, by 0.13 points [+0.003,
  +0.26], and on nothing else. At the same $gamma$ the pseudo-labels add
  1.65, 0.54 and 2.51 points.
]

// The table's rows, so each variant can set its own rules and colours.
#let confidence-header = ([Arm], [Labels], [Margin], [Acc.])
#let confidence-rows = (
  ([DPO], [100 %], [0.52], [.700]),
  ([No pseudo-labels], [87 %], [0.53], [.701]),
  ([ADPO, $gamma$ 1.5], [61 %], [1.40], [.679]),
  ([ADPO, $gamma$ 1.0], [36 %], [2.46], [.640]),
  ([ADPO, $gamma$ 0.5], [22 %], [4.36], [.593]),
)
#let confidence = [
  On held-out pairs, pseudo-labels widen the model's margins, so more pairs
  leave $gamma$ and fewer are queried, while its preference accuracy falls.
  That accuracy is how often training favoured the chosen answer over the
  rejected one, relative to the start, with .5 as chance. Much of the saving
  in labels is that confidence. Why the benchmarks rise all the same is open.
]

#let authors-code = [
  The README's command passes `--Gamma=1.3`, which the alignment handbook's
  parser drops without a word, so it trains with $gamma = 2.0$. Paper,
  README and recipes also disagree on $beta$, the schedule, the epochs and
  dropout, and the query counts the paper reports cannot be produced by
  the released code: the counter is computed and then dropped.
]

#let code-data = [
  `github.com/btwbrauer/rlhf-active-queries`: one YAML file and one JSON
  record per run, and every figure here drawn from the records.
]

#let heads = (
  claim: [The claim],
  decides: [How ADPO decides],
  claims: [Claims we test],
  setup: [Setup],
  trainer: [One trainer for every arm],
  labels: [Labels queried],
  benchmarks: [Benchmarks],
  quality: [Quality against the labels it cost],
  verdicts: [Verdicts],
  confidence: [More confident, not more right],
  authors-code: [What we found in the authors' code],
  code-data: [Code and data],
)

#let fig-labels = "/figures/label-budget.svg"
#let fig-benchmarks = "/figures/benchmarks.svg"
#let fig-quality = "/figures/quality-labels.svg"

// The figures' own colours, so text can name an arm in its colour.
#let dpo-blue = rgb("#2a78d6")
#let ablation-green = rgb("#1baf7a")
#let adpo-orange = rgb("#eb6834")

// Captions for the poster's own figures in figures/poster-*.svg, which the
// landscape drafts use. Same facts as the captions above, said of the new
// figures; no number in them is new.
#let quality-poster-caption = [
  The average over the three benchmarks, in points above DPO, against the
  labels an arm queried. The bars are the 95 % interval of a bootstrap paired
  by seed and question, the open circles single seeds. The shaded half is the
  paper's claim.
]
#let panels-caption = [
  Each benchmark on its own scale: ARC-Challenge with 25 examples in the
  prompt, HellaSwag with 10, TruthfulQA with none. Dashed, the starting
  model; dotted, the same start after full DPO, as its author published it.
]
#let confidence-caption = [
  Mean reward margin and preference accuracy on held-out pairs at the end of
  training, the mean over an arm's seeds.
]
#let fig-quality-poster = "/figures/poster-quality.svg"
#let fig-panels = "/figures/poster-panels.svg"
#let fig-labels-poster = "/figures/poster-labels.svg"
#let fig-confidence = "/figures/poster-confidence.svg"
