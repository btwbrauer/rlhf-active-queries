// The reproducibility report, in the structure of the ML Reproducibility Challenge.
// Build it with `just report`: the figures come from results/ first.
// Grey italic text is a placeholder for the group to replace.

#set document(
  title: "[Re] Reinforcement Learning from Human Feedback with Active Queries",
  author: ("Simon Klipp", "Tim Schmid", "Timon Leupp", "Björn Brauer"),
)
#set page(paper: "a4", margin: 2.5cm, numbering: "1")
#set text(font: "New Computer Modern", size: 11pt, lang: "en")
#set par(justify: true)
#set heading(numbering: "1.1")
#show link: set text(fill: rgb("#2a78d6"))

#let todo(body) = text(fill: rgb("#52514e"), style: "italic")[#body]

#align(center)[
  #text(size: 17pt, weight: "bold")[
    \[Re\] Reinforcement Learning from Human Feedback with Active Queries
  ]
  #v(0.6em)
  Simon Klipp, Tim Schmid, Timon Leupp, Björn Brauer \
  Reinforcement Learning, University of Zurich, autumn 2026
]

#heading(numbering: none)[Reproducibility summary]

*Scope of reproducibility.* We test two claims. First, that ADPO reaches the
quality of DPO with at most half of the preference labels @ji2024active.
Second, that what saves the labels is training on pseudo-labels, not the
choice of which pairs to query: the paper credits the choice, its own
ablations point to the pseudo-labels.

*Methodology.* #todo[How we test them: our implementation, models, data and compute.]

*Results.* #todo[What reproduces and what does not, with numbers.]

*What was easy.* #todo[]

*What was difficult.* #todo[]

*Communication with original authors.* #todo[]

= Introduction

Reinforcement learning from human feedback needs human preference labels, and
they are expensive. Ji, He & Gu @ji2024active propose to ask for a label only
where the model is unsure. Their algorithm ADPO trains like DPO
@rafailov2023dpo, queries the label of a pair when the policy's implicit
reward margin lies within a threshold $gamma$, and trains on its own
prediction otherwise. They report DPO's quality with at most half of the
labels. #todo[Why this matters, and what this report does.]

= Scope of reproducibility

We test two claims, each stated so that it can fail: with the number the
paper reports, the comparison that tests it, and the rule that decides it. One
arm beats another on a benchmark when the 95~% interval of their difference
lies wholly above zero, and falls behind it when the interval lies wholly
below. The difference is the mean over the seeds both arms ran, and its
interval comes from a bootstrap that resamples the seeds and, paired between
the arms, the questions.

+ *ADPO reaches the quality of DPO with at most half of the preference
  labels.* In the paper's LoRA setting, which ours scales down, ADPO queries
  32k of the 61k pairs, 52~%, and averages 63.33 against DPO's 61.60 on the
  three objective benchmarks (appendix C, table 3); seven tenths of that lead
  come from TruthfulQA. With full fine-tuning it queries 26~% (table 1). The
  claim holds if ADPO queries at most half of the labels and falls behind DPO
  on none of the three benchmarks.

+ *What saves the labels is the pseudo-labels, not the choice of queries.*
  The paper credits the choice: ADPO "can effectively select the most
  informative data" (section 7.2). Its ablations point the other way. Without
  pseudo-labels ADPO scores like DPO (appendix D.1, table 4), and of four
  thresholds the smallest, with the fewest labels, scores best (appendix D.2,
  table 5). The paper never compares ADPO with the baseline every claim of
  active learning needs, DPO on a random subset of the same size. We run that
  baseline, ADPO without pseudo-labels at the same $gamma$, where the paper
  compares across different ones, and a sweep over $gamma$ below the paper's
  smallest value of 1.0. The claim fails if ADPO without pseudo-labels beats
  DPO on a random subset of its size on any of the three benchmarks: then the
  choice of queries matters.

= Methodology

== Model descriptions

ADPO is implemented as a subclass of TRL's `DPOTrainer` @vonwerra2020trl; without
$gamma$ it trains exactly as DPO, which the tests check against TRL. Its loss is
checked operation for operation against the authors' code. #todo[The models we train.]

== Datasets

The paper trains on the split `train_prefs` of UltraFeedback
@cui2023ultrafeedback, starting from Zephyr's checkpoint after supervised
fine-tuning @tunstall2023zephyr. It reports 62k labels for DPO, the size of
that split before 8 January 2024, 61,966 pairs. On that day the prompts taken
from TruthfulQA, one of the three benchmarks, left the dataset, and a few
hundred wrong labels were corrected. We train on the version since, 61,135
pairs, pinned to its commit. A sequence holds at most 1,024 tokens. Where the
authors' code cuts a prompt longer than 512 tokens to its last 512 and keeps
the pair, TRL keeps the prompt whole and drops the 1,023 pairs whose prompt
alone fills the 1,024, so every run trains on 60,112. #todo[The subsets we
use.]

== Hyperparameters

#todo[Ours and the paper's, side by side; where paper, README and recipes disagree.]

== Experimental setup and code

Every run is one YAML file in `configs/`. Its record, with the settings, the
commit, the hardware and the logged curves, lies in `results/`, and every figure
here is drawn from those files. The benchmarks run through lm-evaluation-harness
@gao2024lmeval with the paper's settings: ARC-Challenge with 25 examples in the
prompt, HellaSwag with 10 and TruthfulQA with none, scored by `acc_norm`,
`acc_norm` and `mc2`.

== Computational requirements

#todo[GPUs and hours per run. The smoke tests: about 4 minutes of training per run on one RTX 3090, and about 20 minutes for the three benchmarks on a 0.5B model.]

= Results

== Results reproducing the original paper

#figure(
  image("/figures/label-budget.svg", width: 85%),
  caption: [Labels queried over training, for each run.],
)

#figure(
  image("/figures/benchmarks.svg", width: 85%),
  caption: [Benchmark scores with one standard error.],
)

#figure(
  image("/figures/quality-labels.svg", width: 100%),
  caption: [Scores above DPO's against the labels each arm queried. The bars
    are the 95~% interval of a bootstrap paired by seed and question, the
    hollow marks single seeds, the dashed line the starting model.],
)

#todo[One subsection per claim.]

== Results beyond the original paper

#todo[The random baseline, the seeds, anything else we add.]

= Discussion

== What was easy

#todo[]

== What was difficult

The command in the authors' README passes `--Gamma=1.3`, which the alignment
handbook's parser drops without a word, so it trains with $gamma = 2.0$, where
the paper reports 1.3 and 1.5. #todo[More of what made reproducing hard.]

== Communication with original authors

#todo[]

#bibliography("refs.bib", style: "apa")
