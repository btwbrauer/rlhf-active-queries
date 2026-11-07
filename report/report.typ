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

*Methodology.* We implement ADPO as a subclass of TRL's `DPOTrainer`, with its
loss checked against the authors' code operation for operation, and train
Qwen2.5-1.5B after supervised fine-tuning on UltraChat, the recipe of the
paper's Zephyr-β at a fifth of its size, with LoRA on one RTX 3090. Every arm
trains one epoch on the 60,112 pairs of UltraFeedback's `train_prefs` that fit
1,024 tokens, and is scored on ARC-Challenge, HellaSwag and TruthfulQA through
lm-evaluation-harness. Three seeds for every arm but the smallest γ, 22 runs,
about 170 GPU-hours.

*Results.* At γ 1.5 ADPO queries 61~% of the labels and beats DPO on all three
benchmarks, by 1.42, 0.54 and 2.65 points, so the first claim fails on its
threshold alone. At γ 1.0 it queries 36~% and still beats DPO by 1.99, 0.89 and
1.99 points, so the claim holds one threshold lower. At γ 0.5, 22~% of the
labels, it beats DPO on HellaSwag only. The second claim fails narrowly:
without pseudo-labels ADPO queries 87~% and scores within 0.03 points of DPO,
and beats DPO on a random subset of its size by 0.09, 0.12 and 0.24 points, of
which only TruthfulQA's interval excludes zero. DPO on a random 36~% falls
0.25 points behind DPO, so the labels ADPO saves at γ 1.0 are not what random
labels replace.

*What was easy.* TRL's `DPOTrainer` takes the whole loss in one method, so ADPO
is a subclass that replaces `_compute_loss` and inherits the training loop, the
collator, PEFT and the reference log-probabilities. The authors' code is a fork
of the alignment handbook, so their loss could be transcribed into a test and
held bit for bit. lm-evaluation-harness runs the paper's three benchmarks with
the paper's settings out of the box.

*What was difficult.* The released code does not run as published: it pins only
DeepSpeed, and its copied trainer no longer fits a current TRL. The README's
command passes `--Gamma=1.3`, which the handbook's parser drops, so it trains
at γ 2.0. Paper, README and recipes disagree on β, the schedule, the epochs and
dropout, and the LoRA runs name no target modules. The dataset changed under
the paper: TruthfulQA's prompts left UltraFeedback in January 2024, and
TruthfulQA carries most of ADPO's lead. One 24 GB card that also drives a
desktop forces LoRA and two pairs at a time, so an epoch takes seven to nine
hours.

*Communication with original authors.* We did not write to the authors. Their
code is public and answers what the paper leaves out, and where the two
disagree we state both and follow the code. The scope was agreed with the
course's TA instead.

= Introduction

Reinforcement learning from human feedback needs human preference labels, and
they are expensive. Ji, He & Gu @ji2024active propose to ask for a label only
where the model is unsure. Their algorithm ADPO trains like DPO
@rafailov2023dpo, queries the label of a pair when the policy's implicit
reward margin lies within a threshold $gamma$, and trains on its own
prediction otherwise. They report DPO's quality with at most half of the
labels. Each label is a human comparison, and a run needs tens of thousands of
them. Active learning promises to ask only where the model is unsure, and ADPO
is that promise for DPO. Whether it holds decides whether the saving is real
or an artefact of training on the model's own predictions. This report
reproduces the paper's two claims at a fifth of its model size, on one GPU,
and adds the comparison the paper omits: DPO on a random subset of the same
size.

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
checked operation for operation against the authors' code. We train
`AIR-hl/Qwen2.5-1.5B-ultrachat200k`, Qwen2.5-1.5B after supervised fine-tuning
on UltraChat, the recipe of the paper's Zephyr-β at a fifth of its parameters.
LoRA adapts every linear layer of the transformer blocks at rank 64 and α 16,
73.9M trainable parameters, where the authors' code would leave PEFT's default
of `q_proj` and `v_proj`, 8.7M. The frozen weights stay in bfloat16 and the
adapter in float32. We also benchmark the starting checkpoint and
`AIR-hl/Qwen2.5-1.5B-DPO`, a full fine-tune of the same recipe, as reference
points.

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
alone fills the 1,024, so every run trains on 60,112. DPO on a random subset
draws its pairs as a prefix of one shuffle seeded by the run's seed, so the
subsets of one seed are nested and a larger subset contains the smaller ones.
Each subset holds as many pairs as the ADPO arm it is compared with queried on
that seed: 22,182, 22,067 and 22,039 for γ 1.0; 36,887, 37,444 and 37,523 for
γ 1.5; 53,087, 52,562 and 53,205 for the ablation. TRL then drops the pairs
whose prompt alone fills 1,024 tokens, so a subset trains on about 1.7~% fewer
pairs than it drew.

== Hyperparameters

#figure(
  table(
    columns: (auto, 1fr, 1fr),
    align: (left, left, left),
    stroke: none,
    inset: 4pt,
    table.header([Setting], [Paper, appendix C], [Ours]),
    [Model], [Zephyr-β, 7B], [Qwen2.5-1.5B-ultrachat200k],
    [β], [0.1], [0.1],
    [γ], [1.3], [1.5, 1.0, 0.5],
    [Epochs], [1], [1],
    [Effective batch], [64], [64, two pairs accumulated 32 times],
    [Learning rate], [1e-5], [1e-5],
    [Schedule], [linear, 10~% warmup], [linear, 10~% warmup],
    [LoRA rank, α], [64, 16], [64, 16],
    [LoRA targets], [not named; `q_proj`, `v_proj` by default], [every linear layer],
    [Max length], [1,024, prompt cut to 512], [1,024, longer prompts dropped],
    [GPUs], [4 × A100 80 GB], [1 × RTX 3090 24 GB],
  ),
  caption: [The paper's LoRA setting and ours. The README's command and the
    recipes disagree with the paper on β, γ, the schedule, the epochs and
    dropout; see `docs/original-code.md`.],
)

== Experimental setup and code

Every run is one YAML file in `configs/`. Its record, with the settings, the
commit, the hardware and the logged curves, lies in `results/`, and every figure
here is drawn from those files. The benchmarks run through lm-evaluation-harness
@gao2024lmeval with the paper's settings: ARC-Challenge with 25 examples in the
prompt, HellaSwag with 10 and TruthfulQA with none, scored by `acc_norm`,
`acc_norm` and `mc2`.

== Computational requirements

One RTX 3090 with 24 GB, which also drives a desktop and so has about 16 GB
free. A full-epoch run takes 7 to 9 hours, a random subset 3 to 8 hours
depending on its size, and the three benchmarks about 70 minutes on the 1.5B
model. The 22 runs together took about 145 hours of training and 25 of
benchmarking. The smoke tests, on Qwen2.5-0.5B-Instruct and 1,000 pairs, take
about 4 minutes of training and 20 minutes of benchmarking.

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

== Claim 1: DPO's quality with at most half the labels

#figure(
  table(
    columns: (auto, auto, auto, auto, auto, auto, auto),
    align: (left, right, right, right, right, right, right),
    stroke: none,
    inset: 4pt,
    table.header(
      [Arm], [Labels], [Share], [ARC], [HellaSwag], [TruthfulQA], [Mean],
    ),
    [DPO], [60,112], [100~%], [55.09], [68.34], [48.35], [57.26],
    [ADPO, γ 1.5], [36,661], [61~%], [56.51], [68.88], [51.01], [58.80],
    [ADPO, γ 1.0], [21,726], [36~%], [57.08], [69.23], [50.35], [58.89],
    [ADPO, γ 0.5], [13,002], [22~%], [56.14], [69.66], [46.73], [57.51],
  ),
  caption: [The mean over each arm's seeds, and the labels it queried.],
)

At γ 1.5 ADPO queries 61~% of the labels and beats DPO on all three
benchmarks, by 1.42 [+0.23, +2.65], 0.54 [+0.35, +0.74] and 2.65 [+1.85,
+3.51] points, on every seed. The first claim fails on its threshold alone:
61~% is not at most half. At γ 1.0 it queries 36~% and beats DPO by 1.99
[+0.34, +3.61], 0.89 [+0.64, +1.15] and 1.99 [+0.31, +3.68], again on every
seed, so the claim holds one threshold lower. At γ 0.5, 22~% of the labels, it
beats DPO on HellaSwag by 1.31 [+0.98, +1.65] and falls behind on TruthfulQA by
1.68 [−4.14, +0.75], whose interval includes zero; the mean is +0.25 [−0.80,
+1.30].

== Claim 2: the pseudo-labels, not the choice of queries

ADPO without pseudo-labels at γ 1.5 queries 87~% of the labels, 52,065, and
scores within 0.03 points of DPO on the mean: −0.23 [−0.77, +0.31] on ARC,
−0.00 [−0.13, +0.12] on HellaSwag and +0.14 [+0.00, +0.28] on TruthfulQA. The
pseudo-labels are what ADPO's lead comes from: at the same γ they add 1.65
[+0.60, +2.79], 0.54 [+0.36, +0.74] and 2.51 [+1.72, +3.37] points. The choice
of queries adds little but not nothing: without pseudo-labels ADPO beats DPO
on a random subset of its size by 0.09 [−0.43, +0.54], 0.12 [−0.01, +0.25] and
0.24 [+0.08, +0.41] points, and the mean by 0.15 [−0.04, +0.32]. Only
TruthfulQA's interval excludes zero, so the claim fails by the rule of the
scope, on one benchmark and by a quarter of a point.

== Results beyond the original paper

DPO on a random subset of the same size falls behind DPO at every size we ran:
by 0.25 [−0.50, −0.01] points at 22,124 pairs, 0.18 [−0.40, +0.01] at 37,285
and 0.16 [−0.37, +0.02] at 52,951. At 36~% the interval excludes zero, so the
labels ADPO saves at γ 1.0 are not what random labels replace: ADPO leads the
random subset by 1.96 [1.18, 2.74] points. At 61~% a random subset is within
0.18 points of DPO, and ADPO still leads it by 1.72 [1.24, 2.22], so the
comparison at the paper's threshold says less about the query rule than the one
at 36~%.

The seeds agree closely: ADPO at γ 1.0 beats DPO by 1.69, 1.73 and 1.46 points
on the mean, both ADPO arms beat DPO on every seed, and every random subset
falls behind it on every seed. The two thresholds swap places between seeds,
γ 1.5 leading on the first and γ 1.0 on the other two.

What the runs explain is how the labels fall. On the held-out pairs at the end
of training the mean reward margin is 0.52 for DPO and 0.53 without
pseudo-labels, but 1.40 for ADPO at γ 1.5, 2.46 at γ 1.0 and 4.36 at γ 0.5.
The share of those pairs inside γ falls from 0.81 without pseudo-labels to
0.41, 0.17 and 0.04, and held-out preference accuracy from 0.700 for DPO to
0.679, 0.640 and 0.593. Preference accuracy is the share of pairs whose chosen
answer, by GPT-4's rating, has the higher implicit reward: how often training
favoured it over the rejected answer, relative to the start model. It is not
which answer the model finds likelier, and chance is 0.5. Training on its own
predictions widens the model's margins on pairs it never saw, so it asks less
and its preference accuracy falls, while the benchmarks rise.

The random-subset comparison at 36~% was added after the first results, once
the first claim held at γ 1.0 and the comparison at 61~% had shown that random
labels reach DPO's quality there. It is reported as such.

= Discussion

== What was easy

TRL's `DPOTrainer` takes the whole loss in one method, so ADPO is a subclass
that replaces `_compute_loss` and inherits the training loop, the collator,
PEFT and the reference log-probabilities. The authors' code is a fork of the
alignment handbook, so their loss could be transcribed into a test and held bit
for bit. lm-evaluation-harness runs the paper's three benchmarks with the
paper's settings out of the box, and the results files make every figure a
function of the runs rather than of a notebook.

== What was difficult

The command in the authors' README passes `--Gamma=1.3`, which the alignment
handbook's parser drops without a word, so it trains with $gamma = 2.0$, where
the paper reports 1.3 and 1.5. The released code pins only DeepSpeed, so its
copied trainer no longer fits a current TRL, and the LoRA runs name no target
modules. The dataset changed under the paper: TruthfulQA's prompts left
UltraFeedback in January 2024, and TruthfulQA carries most of ADPO's lead. One
24 GB card that also drives a desktop forces LoRA and two pairs at a time, so
an epoch takes seven to nine hours and a sweep over $gamma$ costs days.

== Communication with original authors

We did not write to the authors. Their code is public and answers what the
paper leaves out, and where the two disagree we state both and follow the code.
The scope was agreed with the course's TA instead.

#bibliography("refs.bib", style: "apa")
