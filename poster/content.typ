// The poster's text and its figures, for layout.typ to arrange and
// poster.typ to style. Change wording here. The poster tells its story in
// order: what DPO is, what ADPO changes, what we tested, the main figure, what
// it means, why, and what we had to fix in the original code. Every number
// here is in `just numbers` and the report.

#let ref-mark(ids) = text(size: 22pt, "[" + ids + "]")
#let title = [Fewer labels, same quality?]
#let subtitle = [
  Reproducing _Reinforcement Learning from Human Feedback with Active Queries_
  #ref-mark("1")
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
  $ell_"DPO" = -log sigma (r_theta (x, y_"better") - r_theta (x, y_"worse"))$ #ref-mark("2")
]

// 2. The active part.
#let adpo = [
  Before *Active DPO (ADPO)* asks for a pair's label, it checks how sure the
  model is. The margin $m$ measures how much more reward the model gives one
  answer than the other. If $|m|$ is at or below a threshold $gamma$, the model is
  unsure: ADPO asks for the label and trains as DPO does. Otherwise it skips
  the label and treats the answer the model prefers as the better one, a
  *pseudo-label*.
]
// ADPO's margin, which needs no label: answer 1 and answer 2, not better and worse.
#let adpo-rule = [
  $m = r_theta (x, y^1) - r_theta (x, y^2)$, before the label is known #ref-mark("1")
]
// 3. What we tested and how.
#let test = [
  ADPO picks _which_ pairs to label and trains on pseudo-labels for the rest.
  To tell the two apart, we add a control the paper never ran: ADPO without
  pseudo-labels against DPO on a *random* subset of equally many labels.
]
#let claims = (
  [ADPO reaches DPO's quality with about half the labels #ref-mark("1"). We
    test this with a strict 50#sym.space.nobreak% cutoff.],
  [Pseudo-labels let ADPO match DPO's performance with fewer preference-label
    queries. The choice of which pairs to query contributes nothing to that saving.],
)
#let setup = (
  [LoRA fine-tuning #ref-mark("3") on Qwen2.5-1.5B #ref-mark("4")],
  [60,112 preference pairs from UltraFeedback #ref-mark("5"), #ref-mark("6")],
  [Scored on ARC, HellaSwag and TruthfulQA #ref-mark("7")–#ref-mark("9")],
  [ADPO at $gamma$ = 1.5 (the paper's LoRA setting #ref-mark("1")), 1.0 and 0.5],
  [3 seeds per configuration, 1 for $gamma$ = 0.5],
  [22 runs on one RTX 3090],
)

#let quality-caption = [
  Mean benchmark score above DPO in percentage points. Bars show 95 % bootstrap
  intervals over seeds and questions #ref-mark("10"). Circles show single seeds.
  Shading marks the study's 50#sym.space.nobreak% label target at or above DPO's
  score. The dotted line shows AIR-hl's full DPO checkpoint #ref-mark("11").
  The two 53k arms test Claim 2 at the same label budget.
]

// 4. What the results mean, one finding per column, then the answer.
#let findings = (
  (
    [At the paper's threshold, $gamma$ = 1.5],
    [ADPO beats DPO on all three benchmarks, by 1.5 points on average. But it
      asks for *61 %* of the labels, not at most 50 %. Claim 1 fails.],
  ),
  (
    [Exploratory: $gamma$ = 1.0],
    [ADPO asks for only *36 %* of the labels and still beats DPO, by 1.6
      points. DPO on a random 36 % falls behind. Claim 1 holds.],
  ),
  (
    [Where the gain comes from],
    [Without pseudo-labels, ADPO matches DPO. Query selection beats random
      by *0.13* points on one benchmark, so Claim 2 narrowly fails.
      Pseudo-labels add #box[*1.6* points].],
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
  Signed reward margin and preference accuracy on held-out pairs, averaged over seeds.
]
#let confidence = [
  With pseudo-labels, reward margins grow and the model queries fewer labels.
  Agreement with held-out labels falls from DPO's 70 % to 68 % at
  $gamma = 1.5$ and 59 % at 0.5. Benchmark scores still rise.
]

// 5. What we had to do to reproduce the paper at all.
#let reproduced = (
  [*We re-implemented ADPO* in TRL #ref-mark("12"), Hugging Face's library for preference
    training, on its current version. Our loss matches the authors' code
    exactly.],
  [*The authors' code does not count labels* #ref-mark("13"), so the paper's main result
    cannot be checked, and it cannot run ADPO without pseudo-labels. We added both.],
)

#let reference(number, body) = grid(
  columns: (2.1em, 1fr),
  "[" + str(number) + "]",
  body,
)

#let references = (
  (
    reference(1)[K. Ji et al., “RLHF with Active Queries,” _TMLR_, 2025. #link("https://openreview.net/forum?id=EScatQaRxz")[OpenReview: EScatQaRxz].],
    reference(2)[R. Rafailov et al., “Direct Preference Optimization,” _NeurIPS_, 2023. #link("https://arxiv.org/abs/2305.18290")[arXiv:2305.18290].],
    reference(3)[E. J. Hu et al., “LoRA,” _ICLR_, 2022. #link("https://arxiv.org/abs/2106.09685")[arXiv:2106.09685].],
    reference(4)[AIR-hl, #link("https://huggingface.co/AIR-hl/Qwen2.5-1.5B-ultrachat200k")[“AIR-hl/Qwen2.5-1.5B-ultrachat200k,”] Hugging Face model card, 2024.],
  ),
  (
    reference(5)[G. Cui et al., “UltraFeedback,” _ICML_, 2024. #link("https://arxiv.org/abs/2310.01377")[arXiv:2310.01377].],
    reference(6)[Hugging Face H4, #link("https://huggingface.co/datasets/HuggingFaceH4/ultrafeedback_binarized/tree/3949bf5f8c17c394422ccfab0c31ea9c20bdeb85")[“HuggingFaceH4/ultrafeedback\_binarized,”] dataset rev. 3949bf5, 2024.],
    reference(7)[P. Clark et al., “ARC: The AI2 Reasoning Challenge,” 2018. #link("https://arxiv.org/abs/1803.05457")[arXiv:1803.05457].],
    reference(8)[R. Zellers et al., “HellaSwag,” _ACL_, 2019. #link("https://aclanthology.org/P19-1472/")[ACL Anthology: P19-1472].],
  ),
  (
    reference(9)[S. Lin et al., “TruthfulQA,” _ACL_, 2022. #link("https://aclanthology.org/2022.acl-long.229/")[ACL Anthology: 2022.acl-long.229].],
    reference(10)[A. B. Owen, “The Pigeonhole Bootstrap,” _AOAS_, 2007. #box(link("https://doi.org/10.1214/07-AOAS122")[doi: 10.1214/07-AOAS122]).],
    reference(11)[AIR-hl, #link("https://huggingface.co/AIR-hl/Qwen2.5-1.5B-DPO")[“AIR-hl/Qwen2.5-1.5B-DPO,”] Hugging Face model card, 2024.],
    reference(12)[L. von Werra et al., “TRL,” v1.14.1. #link("https://github.com/huggingface/trl")[github.com/huggingface/trl].],
    reference(13)[K. Ji, “ActiveQuery,” commit e9958f2. #link("https://github.com/jkx19/ActiveQuery")[github.com/jkx19/ActiveQuery].],
  ),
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
