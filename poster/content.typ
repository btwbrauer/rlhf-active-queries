// The poster's text and its figures, for layout.typ to arrange and
// poster.typ to style. Change wording here. The poster tells its story in
// order: what DPO is, what ADPO changes, what we tested, the main figure, what
// it means, why, and what we had to fix in the original code. Every number
// here is in `just numbers` and the report.

#let title = [Fewer labels, same quality?]
#let subtitle = [
  Reproducing _Reinforcement Learning from Human Feedback with Active Queries_
  (Ji, He & Gu, 2024)
]
#let authors = ([Björn Brauer], [Simon Klipp], [Tim Schmid], [Timon Leupp])
#let affiliation = [Reinforcement Learning, University of Zurich, autumn 2026]
#let address = "github.com/btwbrauer/rlhf-active-queries"

// 1. Background: where DPO sits in training a language model, and how it works.
#let dpo = [
  A chat model is trained in stages: first to continue text, then on example
  dialogues, and last on _preferences_, so that it answers the way people
  prefer. For this last stage, someone labels which of two answers to a prompt
  is better.

  *Direct preference optimization (DPO)* trains the model on these labelled
  pairs. An answer's _reward_ measures how much more likely the model is to
  give it than a frozen copy of itself from before this stage. For every pair, DPO
  raises the reward of the preferred answer and lowers that of the other.
  So DPO needs a label for every pair it trains on.
]
// DPO's reward and loss, which use the label, one per row.
#let dpo-rule = [
  $r_theta = beta log pi_theta \/ pi_"frozen"$ \
  $cal(L)_"DPO" = -log sigma (r_theta (x, y_"better") - r_theta (x, y_"worse"))$
]

// 2. The active part.
#let adpo = [
  Before *Active DPO (ADPO)* asks for a pair's label, it checks how sure the
  model is. The margin $m$ measures how much more reward the model gives one
  answer than the other. If $|m|$ is below a threshold $gamma$, the model is
  unsure: ADPO asks for the label and trains as DPO does. Otherwise it skips
  the label and treats the answer the model prefers as the better one, a
  *pseudo-label*.
]
// ADPO's margin, which needs no label: answer 1 and answer 2, not better and worse.
#let adpo-rule = [
  $m = r_theta (x, y^1) - r_theta (x, y^2)$, before the label is known
]
// 3. What we tested and how.
#let test = [
  ADPO picks _which_ pairs to label and trains on pseudo-labels for the rest.
  To tell the two apart, we add a control the paper never ran: ADPO without
  pseudo-labels against DPO on a *random* subset of equally many labels.
]
#let claims = (
  [The paper's: ADPO reaches DPO's quality with at most half of the labels.],
  [Ours: the pseudo-labels, not the choice of pairs, make up for the missing
    labels.],
)
#let setup = (
  [Qwen2.5-1.5B, fine-tuned with LoRA],
  [60,112 preference pairs from UltraFeedback],
  [Scored on ARC, HellaSwag and TruthfulQA, as in the paper],
  [ADPO at $gamma$ = 1.5 (the paper's value), 1.0 and 0.5],
  [3 seeds per configuration, 1 for $gamma$ = 0.5],
  [22 runs on one RTX 3090],
)

#let quality-caption = [
  Accuracy averaged over the three benchmarks, in percentage points above DPO
  trained on all labels. Bars: 95 % interval of a bootstrap over seeds and
  questions; circles: single seeds. Shaded: where the paper's claim holds.
  ADPO without pseudo-labels and DPO on a random 53k label the same number of
  pairs, chosen by ADPO's rule or at random: the test of Claim 2.
]

// 4. What the results mean, one finding per column, then the answer.
#let findings = (
  (
    [At the paper's threshold, $gamma$ = 1.5],
    [ADPO beats DPO on all three benchmarks, by 1.5 points on average. But it
      asks for *61 %* of the labels, not at most 50 %. Claim 1 fails.],
  ),
  (
    [One threshold lower, $gamma$ = 1.0],
    [ADPO asks for only *36 %* of the labels and still beats DPO, by 1.6
      points. DPO on a random 36 % falls behind. Claim 1 holds.],
  ),
  (
    [Where the gain comes from],
    [Without pseudo-labels, ADPO only matches DPO. Choosing pairs beats
      random by just *0.13* points, on one benchmark: Claim 2 narrowly fails.
      Pseudo-labels add *1.6*.],
  ),
)
#let answer = [
  below the paper's threshold, ADPO beats DPO with under half the labels,
  mostly thanks to its pseudo-labels.
]

#let labels-caption = [
  Labels asked for so far, over one epoch of training, seed 1. ADPO asks less
  often as its margins grow; DPO needs a label for every pair.
]

#let confidence-caption = [
  Measured on held-out pairs after training; the mean over each
  configuration's seeds.
]
#let confidence = [
  Pseudo-labels make the model more certain, even on pairs it never saw, so it
  asks less. But the lower $gamma$, the less often it agrees with the true
  labels: 68 % at $gamma = 1.5$ and 59 % at 0.5, against DPO's 70 %. Its
  benchmark scores still rise; why is an open question.
]

// 5. What we had to do to reproduce the paper at all.
#let reproduced = (
  [*We re-implemented ADPO* in TRL, Hugging Face's library for preference
    training, on its current version. Our loss matches the authors' code
    exactly.],
  [*The authors' code does not count labels*, so the paper's main result
    cannot be checked, and it cannot run ADPO without pseudo-labels. We added both.],
)

#let heads = (
  dpo: [Background: DPO],
  adpo: [The active part: ADPO],
  test: [Our test],
  setup: [Setup],
  quality: [ADPO beats DPO, and random labels too],
  findings: [What the results mean],
  labels: [ADPO asks less as it trains],
  confidence: [Plot twist: bolder, not wiser],
  reproduced: [What reproducing the code took],
)
#let qr-label = [Report, code and all 22 runs]

#let fig-quality = "/figures/poster-quality.svg"
#let fig-labels = "/figures/poster-labels.svg"
#let fig-confidence = "/figures/poster-confidence.svg"
