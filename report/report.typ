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

*Scope of reproducibility.* #todo[The claims of @ji2024active that we test, one sentence each.]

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

#todo[The claims, as agreed with the TA, each with the evidence the paper gives for it.]

= Methodology

== Model descriptions

ADPO is implemented as a subclass of TRL's `DPOTrainer` @vonwerra2020trl; without
$gamma$ it trains exactly as DPO, which the tests check against TRL. Its loss is
checked operation for operation against the authors' code. #todo[The models we train.]

== Datasets

The paper trains on UltraFeedback @cui2023ultrafeedback, 61,135 pairs in the
split `train_prefs`, starting from Zephyr's checkpoint after supervised
fine-tuning @tunstall2023zephyr. #todo[The data and subsets we use.]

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
