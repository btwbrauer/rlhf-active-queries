// The reproducibility report, in the structure of the ML Reproducibility Challenge.
// Build it with `just report`: the figures come from results/ first.
// Grey italic text is a placeholder for the group to replace.

#set document(
  title: "[Re] Reinforcement Learning from Human Feedback with Active Queries",
  author: ("Björn Brauer", "Simon Klipp", "Tim Schmid", "Timon Leupp"),
)
#set page(paper: "a4", margin: 2.5cm, numbering: "1")
#set text(font: "New Computer Modern", size: 11pt, lang: "en")
#set par(justify: true)
#set heading(numbering: "1.1")
#show link: set text(fill: rgb("#2a78d6"))
#show table: set par(justify: false)
#show table: set text(size: 10pt)

#let todo(body) = text(fill: rgb("#52514e"), style: "italic")[#body]

#align(center)[
  #text(size: 17pt, weight: "bold")[
    \[Re\] Reinforcement Learning from Human Feedback with Active Queries
  ]
  #v(0.6em)
  Björn Brauer, Simon Klipp, Tim Schmid, Timon Leupp \
  Reinforcement Learning, University of Zurich, autumn 2026
]

#heading(numbering: none)[Reproducibility summary]

*Scope of reproducibility.* We test two claims. First, that ADPO reaches the
quality of DPO with at most half of the preference labels @ji2024active.
Second, that what saves the labels is training on pseudo-labels, not the
choice of which pairs to query: the paper credits the choice, its own
ablations point to the pseudo-labels.

*Methodology.* One trainer, a subclass of TRL's `DPOTrainer`
@vonwerra2020trl, runs every arm of the study: DPO, ADPO, ADPO without
pseudo-labels and DPO on a random subset of a given size differ in a setting
and not in a line of code. We train `AIR-hl/Qwen2.5-1.5B-ultrachat200k`, a
1.5B model after supervised fine-tuning on UltraChat, with LoRA at the paper's
LoRA settings (rank 64, α 16, β 0.1, γ 1.5, learning rate 1e-5, batch 64, one
epoch) on the 60,112 pairs of UltraFeedback that fit a length of 1,024 tokens.
Each arm runs on three seeds, ADPO at $gamma$ 0.5 on one, and every run is
scored on ARC-Challenge,
HellaSwag and TruthfulQA through lm-evaluation-harness @gao2024lmeval. All of
it on one RTX 3090, about nine hours a run with its benchmarks, about 180
GPU-hours for the 22 runs.

*Results.* The first claim fails at the threshold the paper uses for its LoRA
runs and holds one threshold below it. At $gamma$ 1.5 ADPO beats DPO on all
three benchmarks over three seeds, by 1.42, 0.54 and 2.65 points, but queries
61~% of the labels, where the claim allows half and the paper has 52~%. At
$gamma$ 1.0 it queries 36~% and beats DPO on all three, by 1.99, 0.89 and 1.99
points, where DPO on a random 36~% of the pairs falls 0.29 points behind DPO
on the average [−0.52, −0.08]. The second claim fails narrowly, by the rule we set for it: without
pseudo-labels ADPO beats DPO on a random subset of its size on HellaSwag, by
0.13 points [+0.003, +0.26], and on neither of the others, while at the same
$gamma$ the pseudo-labels add 1.65, 0.54 and 2.51 points. They also inflate
the model's margins: pairs leave the threshold while held-out preference
accuracy falls, so much of the saving in labels is the model's growing
confidence, not better judgement.

*What was easy.* Implementing ADPO on a current TRL, because the paper states
its algorithm precisely and the first author published the code; the data and
evaluation pipelines, because the alignment handbook and lm-evaluation-harness
already do it; and running the study, because one 1.5B model with LoRA fits a
24 GB card and finishes overnight.

*What was difficult.* The paper and its code disagree on enough settings that
we had to decide which one we reproduce, and the code cannot produce the query
counts the paper reports. Beyond that, the study is a compute-bound sequence
of nine-hour runs on the machine one of us also works at.

*Communication with original authors.* We wrote to the three authors on 28
October 2026 with five questions, on $gamma$, the revision of the data, the
query counts, the ablation and the evaluation, and have no answer so far.

= Introduction

Reinforcement learning from human feedback needs human preference labels, and
they are expensive. Ji, He & Gu @ji2024active propose to ask for a label only
where the model is unsure. Their algorithm ADPO trains like DPO
@rafailov2023dpo, queries the label of a pair when the policy's implicit
reward margin lies within a threshold $gamma$, and trains on its own
prediction otherwise. They report DPO's quality with at most half of the
labels, and their ablations suggest that the pseudo-labels, not the choice of
queries, carry that saving.

That difference decides what the method is good for. If the saving comes from
the selection, the query rule is the contribution, and every label it does not
ask for is one the model did not need. If it comes from the pseudo-labels, the
algorithm trains on data whose labels nobody verified, and its value depends
on how far that is safe. This report tests both claims at a fifth of the
paper's model size and adds the baseline the paper never runs, DPO on a random
subset of as many pairs as an arm queried.

= Scope of reproducibility

We test two claims, each stated so that it can fail: with the number the
paper reports, the comparison that tests it, and the rule that decides it. One
arm beats another on a benchmark when the 95~% interval of their difference
lies wholly above zero, and falls behind it when the interval lies wholly
below. The difference is the mean over the seeds both arms ran, and its
interval comes from a bootstrap of 100,000 draws that resamples the seeds and,
paired between the arms, the questions. Labels are counted as the run counted them: the sum
over the epoch of the pairs whose preference was queried, against DPO's 60,112
pairs, the share the paper reports too.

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

We train one model: `AIR-hl/Qwen2.5-1.5B-ultrachat200k`, Qwen2.5-1.5B after
supervised fine-tuning on UltraChat, without any preference training before
ours. It is the recipe of the paper's Zephyr-β, which is also Mistral-7B after
SFT on UltraChat, on a model a fifth of its size, and it replaces the paper's
7B model because a 7B model does not train with LoRA on a 24 GB card.

Two models we only benchmark, against which every run is read: the starting
model itself, and `AIR-hl/Qwen2.5-1.5B-DPO`, the same weights after full DPO
on the same dataset, which the model's authors published as the reference
point of the recipe.

ADPO is implemented as a subclass of TRL's `DPOTrainer`
@vonwerra2020trl; without $gamma$ it trains exactly as DPO, which the tests
check against TRL. Its loss is checked operation for operation against the
authors' code. The override replaces `DPOTrainer._compute_loss`, and TRL is
pinned exactly because the override relies on that method and on the layout of
the batch it receives. A second setting, `pseudo_labels: false`, drops the
pairs that were not queried from the gradient instead of training them on the
policy's own prediction, which is the ablation of the paper's appendix D.1.
DPO on a random subset is DPO with a subset size: the pairs are the prefix of
one shuffle drawn with the run's seed, so the subsets of one seed are nested.

== Datasets

The paper trains on the split `train_prefs` of UltraFeedback
@cui2023ultrafeedback, starting from Zephyr's checkpoint after supervised
fine-tuning @tunstall2023zephyr. The preferences of that dataset are GPT-4's
ratings of the answers, not human judgements, so a query, in the paper's runs
and in ours, reads a stored label and asks nobody. The paper reports 62k labels
for DPO, the size of
that split before 8 January 2024, 61,966 pairs. On that day the prompts taken
from TruthfulQA, one of the three benchmarks, left the dataset, and a few
hundred wrong labels were corrected. We train on the version since, 61,135
pairs, pinned to its commit. A sequence holds at most 1,024 tokens. Where the
authors' code cuts a prompt longer than 512 tokens to its last 512 and keeps
the pair, TRL keeps the prompt whole and drops the 1,023 pairs whose prompt
alone fills the 1,024, so every run trains on 60,112.

A random subset holds as many pairs as an arm queried on the same seed, so its
size differs from seed to seed. To match the labels of ADPO without
pseudo-labels, 52,199, 51,682 and 52,315 on the three seeds, the subsets draw
53,087, 52,562 and 53,205 of the 61,135 pairs; to match ADPO's 36,270, 36,817
and 36,895 at $gamma$ 1.5, they draw 36,887, 37,444 and 37,523; to match its
21,811, 21,698 and 21,670 at $gamma$ 1.0, they draw 22,182, 22,067 and 22,039. They draw 1.7~% more than they
need because TRL drops the overlong pairs after the draw. The runs of one budget form one arm, which the figures
name by the mean of their sizes.

== Hyperparameters

The paper's appendix C states the settings of its LoRA runs; we take them and
change two things: a smaller model, and three seeds instead of one. @tab-hparams
sets the two side by side.

#figure(
  table(
    columns: (auto, auto, auto),
    align: (left, left, left),
    stroke: none,
    inset: (x: 0.5em, y: 3pt),
    table.header([], [Paper, appendix C], [Ours]),
    [model], [Zephyr-7B-β after SFT], [Qwen2.5-1.5B after SFT],
    [adaptation], [LoRA, rank 64, α 16], [the same],
    [target modules], [not stated], [every linear layer of the blocks],
    [dropout], [0.1], [0.1, off in TRL's DPO],
    [$beta$], [0.1], [0.1],
    [$gamma$], [1.5], [1.5, and below it 1.0 and 0.5],
    [learning rate], [1e-5, linear, warm-up 0.1], [the same],
    [batch], [4 × 4 accumulated on 4 GPUs = 64], [2 × 32 on one = 64],
    [epochs], [1], [1],
    [max. length], [1,024 tokens], [the same],
    [hardware], [4 × RTX A6000, 49 GB each], [1 × RTX 3090, 24 GB],
    [training], [roughly 7 hours], [about 7.5 hours],
    [seeds], [1], [3],
  ),
  caption: [The settings of the study against the paper's LoRA runs. Both
    start models are after supervised fine-tuning on UltraChat.],
) <tab-hparams>

The paper names no LoRA target modules and publishes no LoRA recipe. Given
`use_peft` alone, the alignment handbook leaves them unset and PEFT adapts its
default for Qwen2, `q_proj` and `v_proj`; we adapt every linear layer of the
transformer blocks instead, which trains 73.9M parameters at rank 64 where the
two projections would train 8.7M. The frozen weights stay in bfloat16 and the
adapter trains in float32, where a step of 1e-5 is not rounded away.

== Experimental setup and code

Every run is one YAML file in `configs/`. Its record, with the settings, the
commit, the hardware and the logged curves, lies in `results/`, and every figure
here is drawn from those files. Each run also logs live to an MLflow server,
which is how a run of nine hours can be watched; the figures read only the
committed records, so every figure traces back to the runs it shows. The benchmarks run through lm-evaluation-harness
@gao2024lmeval with the paper's settings: ARC-Challenge with 25 examples in the
prompt, HellaSwag with 10 and TruthfulQA with none, scored by `acc_norm`,
`acc_norm` and `mc2`. AlpacaEval and MT-Bench, which need GPT-4 as the judge,
the paper itself skips in its LoRA runs, and so do we.

== Computational requirements

A run on all 60,112 pairs trains for one epoch in about 7.5 hours on one RTX
3090, and its benchmarks, in a process of their own, take 1.2 hours more. The
reference log-probabilities take another 1.6 hours, once per seed and set of
pairs, since the runs that share both share them. A run trains two pairs at a
time, 32 accumulated, with gradient checkpointing on, and peaks at about 11 GB
of the card's 24 GB, of which the desktop it also drives takes about 8. ADPO
trains as long as DPO, since it still runs every pair through the model before
it decides which to query, where DPO on a random subset at ADPO's budget trains
in about 4.3 hours and at the budget of $gamma$ 1.0 in about 2.8. The 22 runs of
the study took about 180 GPU-hours. Two runs were stopped and resumed from a
checkpoint, so their records time only the steps after it: seed 3 of ADPO at
$gamma$ 1.0, resumed at step 900 of 940, about 7.3 hours in all, and seed 3 of
the random subset at the budget of $gamma$ 1.0, resumed at step 100 of 339.

Smoke tests: the two configs in `configs/` fully fine-tune a 0.5B model on
1,000 pairs with $gamma$ 1.5 and without it, about four minutes of training
each, and about twenty minutes for the three benchmarks. They check the
pipeline end to end on the same card before a night goes into a study run.

= Results

The arms of the study are in @tab-arms, the two models we only benchmarked in
@tab-controls.

#figure(
  table(
    columns: (auto, auto, auto, auto, auto, auto, auto, auto),
    align: (left, right, right, right, right, right, right, right),
    stroke: none,
    inset: (x: 0.5em, y: 3pt),
    table.header(
      [Arm],
      [Seeds],
      [Labels],
      [ARC],
      [HellaSwag],
      [TruthfulQA],
      [Average],
      [Pref. acc.],
    ),
    [DPO], [3], [60,112], [55.09], [68.34], [48.35], [57.26], [.700],
    [ADPO, $gamma$ 1.5], [3], [36,661], [56.51], [68.88], [51.01], [58.80], [.679],
    [ADPO, $gamma$ 1.5, no PL], [3], [52,065], [54.86], [68.33], [48.49], [57.23], [.701],
    [Random, no-PL budget], [3], [52,075], [54.81], [68.20], [48.28], [57.10], [.701],
    [Random, $gamma$ 1.5 budget], [3], [36,511], [54.78], [68.22], [48.25], [57.08], [.695],
    [ADPO, $gamma$ 1.0], [3], [21,726], [57.08], [69.23], [50.35], [58.89], [.640],
    [Random, $gamma$ 1.0 budget], [3], [21,718], [54.69], [68.09], [48.12], [56.97], [.686],
    [ADPO, $gamma$ 0.5], [1], [13,002], [56.14], [69.66], [46.73], [57.51], [.593],
  ),
  caption: [The arms of the study, scores in %, the means over their seeds. Labels
    are the preference labels a run queried, out of DPO's 60,112 pairs, as its
    record counts them; on seed 1 the log of the random subset at the budget of
    $gamma$ 1.5 ends seven steps early, so it counts 35,840 of its 36,270 pairs. Held-out
    preference accuracy, at the end of training, is the share of the roughly 2,000
    held-out pairs whose chosen answer has the higher implicit reward
    $r_theta = beta log pi_theta \/ pi_"ref"$: how often training favoured it over
    the rejected answer, relative to the starting model, and not which answer the
    model finds likelier. Chance is .5. PL is pseudo-labels, and random is DPO on a random subset as large as an arm's
    labels on the same seed.],
) <tab-arms>

#figure(
  table(
    columns: (auto, auto, auto, auto, auto),
    align: (left, right, right, right, right),
    stroke: none,
    inset: (x: 0.5em, y: 3pt),
    table.header([Model we only benchmarked], [ARC], [HellaSwag], [TruthfulQA], [Average]),
    [start: `Qwen2.5-1.5B-ultrachat200k`], [54.18], [67.68], [47.10], [56.32],
    [control: `Qwen2.5-1.5B-DPO`, full fine-tuning], [57.08], [69.15], [50.00], [58.74],
  ),
  caption: [The starting model and the model's authors' own DPO checkpoint, in %.
    Both are scored with the same harness and settings as our runs.],
) <tab-controls>

== Results reproducing the original paper

#figure(
  image("/figures/label-budget.svg", width: 85%),
  caption: [Labels queried over training, each arm on its first seed.],
)

#figure(
  image("/figures/benchmarks.svg", width: 85%),
  caption: [Benchmark scores, the mean over an arm's seeds with one standard
    error.],
)

#figure(
  image("/figures/quality-labels.svg", width: 100%),
  caption: [Scores above DPO's against the labels each arm queried. The bars
    are the 95~% interval of a bootstrap paired by seed and question, the
    hollow marks single seeds, the dashed line the starting model.],
)

=== Claim 1: DPO's quality with half the labels

At the paper's threshold the claim fails, on the labels and not on the
quality. ADPO at $gamma$ 1.5 beats DPO on all three benchmarks over three
seeds: by 1.42 points on ARC-Challenge [+0.23, +2.65], by 0.54 on HellaSwag
[+0.35, +0.74] and by 2.65 on TruthfulQA [+1.85, +3.51], and by 1.54 on the
average [+1.02, +2.06], on every seed. The paper's lead of 1.73 points lies
inside that interval, and as in the paper more than half of it comes from
TruthfulQA. But ADPO queried 36,661 labels, 61~% of the 60,112 that DPO
trained on, where the claim allows at most half and the paper reports 52~%.
The first figure shows how the count comes about: the share of pairs queried
per batch falls from 1.0 at the start, where the policy has not left its
reference and every pair lies inside $gamma$, to about 0.4 at the end of the
epoch, and its mean over the epoch is 0.61.

One threshold lower the claim holds. ADPO at $gamma$ 1.0 queried 21,726 labels,
36~%, where the paper's table 5 has 26~%, and beat DPO by 1.99 points on
ARC-Challenge [+0.34, +3.61], by 0.89 on HellaSwag [+0.64, +1.15] and by 1.99 on
TruthfulQA [+0.31, +3.68], and by 1.63 on the average [+0.85, +2.39], on every
seed.

Reaching DPO's quality says little about the query rule, though. DPO on as many
random pairs as ADPO queried at $gamma$ 1.5 scores like DPO on all of them,
−0.31 points on ARC-Challenge [−0.97, +0.26], −0.12 on HellaSwag [−0.24, +0.003]
and −0.11 on TruthfulQA [−0.24, +0.03], inside the interval on each, though on
HellaSwag only just. So at this scale DPO hardly needs the other 39~% of its
pairs either. What sets ADPO apart is that it goes beyond DPO: it beats that
random subset by 1.73 points [+0.63, +2.90], 0.66 [+0.46, +0.87] and 2.76
[+1.94, +3.62].

At the budget of $gamma$ 1.0 the random subset no longer keeps up. DPO on a
random 36~% of the pairs falls behind DPO by 0.29 points on the average
[−0.52, −0.08], by 0.25 on HellaSwag [−0.41, −0.08] and by 0.23 on TruthfulQA
[−0.46, −0.002], and on ARC-Challenge by 0.40 inside the interval [−1.08,
+0.20]; it falls behind on every seed. ADPO at $gamma$ 1.0 beats it by 2.39
points [+0.85, +3.93], 1.14 [+0.85, +1.43] and 2.23 [+0.52, +3.93], and by 1.92
on the average [+1.15, +2.69]. So the budget where the first claim holds is
one where a random subset does lose quality, and ADPO's saving there is not one
any subset of that size would give. This comparison compares the whole of
ADPO, its queries and its pseudo-labels, with random labels; which of the two
does the work is the second claim. We added it after the first results, once
the claim held at $gamma$ 1.0 and a random 61~% had come out level with DPO.

=== Claim 2: the pseudo-labels, not the selection

By the rule we set for it the claim fails, narrowly. ADPO without
pseudo-labels beats DPO on a random subset of its size on HellaSwag, by 0.13
points [+0.003, +0.26], 16, 8 and 15 of the 10,042 questions net on the three
seeds, and not on ARC-Challenge, +0.06 [−0.40, +0.48], or TruthfulQA, +0.21
[−0.01, +0.41]. On the average it leads by 0.13 [−0.03, +0.30]. One benchmark
is enough, so the choice of queries does matter.

Two things limit what that verdict says. The bound lies next to zero: at
10,000 draws of the bootstrap it moved between 0 and +0.007 with the
bootstrap's own seed, so we draw it 100,000 times, where it holds at +0.003,
as it does at a million. And a rule that any of three benchmarks can trigger
would fail the claim about 7~% of the time even if the choice of queries did
nothing, were the benchmarks independent. We report the verdict as the rule
gives it, and its size next to it.

The size is small. The 0.13 points on HellaSwag are a quarter of the 0.54 the
pseudo-labels add there at the same $gamma$ [+0.36, +0.74], and about what DPO
loses by training on 87~% of the pairs at random, −0.13 [−0.27, +0.003]. On
ARC-Challenge and TruthfulQA, where the pseudo-labels add 1.65 [+0.60, +2.79]
and 2.51 [+1.72, +3.37], the choice of queries adds nothing we can resolve.
Without pseudo-labels ADPO scores like DPO, inside the interval on
ARC-Challenge and HellaSwag and 0.14 points above it on TruthfulQA [+0.001,
+0.28], while querying 87~% of the labels. So the first half of the claim
stands, the pseudo-labels carry ADPO's lead, and what fails is the second:
that the choice of queries adds nothing at all.

== Results beyond the original paper

*The pseudo-labels save labels by inflating the margins.* At the same
threshold ADPO queries 87~% of the labels without pseudo-labels and 61~% with
them. The paper's table 4 shows the same, with 32k queries at $gamma$ 1.5 with
pseudo-labels and 38k to 43k at the smaller thresholds 0.8 to 1.2 without
them. @tab-margins shows why on the held-out pairs at the end of training.
Without pseudo-labels the mean reward margin stays at DPO's level. With them
it grows, to 2.7 times DPO's at $gamma$ 1.5 and more than 8 times at $gamma$
0.5, the share of pairs inside $gamma$ falls with it, and so does preference
accuracy. Training on its own predictions
widens the model's margins on pairs it never saw, so more pairs look sure and
fewer are queried. Much of the saving in labels is that confidence, and not
better judgement.

#figure(
  table(
    columns: (auto, auto, auto, auto, auto),
    align: (left, right, right, right, right),
    stroke: none,
    inset: (x: 0.5em, y: 3pt),
    table.header([Arm], [Labels], [Mean margin], [Inside $gamma$], [Pref. acc.]),
    [DPO], [100~%], [0.52], [], [.700],
    [ADPO, $gamma$ 1.5, no PL], [87~%], [0.53], [.81], [.701],
    [ADPO, $gamma$ 1.5], [61~%], [1.40], [.41], [.679],
    [ADPO, $gamma$ 1.0], [36~%], [2.46], [.17], [.640],
    [ADPO, $gamma$ 0.5], [22~%], [4.36], [.04], [.593],
  ),
  caption: [The share of labels an arm queried against its mean reward margin, the
    share of pairs inside its threshold and its preference accuracy, all three on
    the held-out pairs at the end of training. The means over three seeds,
    $gamma$ 0.5 on seed 1.],
) <tab-margins>

*A smaller threshold saves labels without losing benchmark points, down to a
floor.* From $gamma$ 1.5 to 1.0 the labels fall from 61~% to 36~% and ADPO keeps
its lead over DPO on the average, 1.54 and 1.63 points; the difference between
the two thresholds is +0.09 [−0.45, +0.62]. $gamma$ 1.0 gains on HellaSwag, +0.35
[+0.15, +0.55], and what it gives up on TruthfulQA, −0.66 [−1.83, +0.51], lies
inside the interval. The paper's appendix D.2 sees the same shape between 1.0 and
1.8: fewer queries with a smaller threshold, and the best average at 1.0. Below
it, the shape breaks. At $gamma$ 0.5, with 22~% of the labels, the lead on the
average is 0.25 points on the one seed we ran, where the other two thresholds lead
by 1.77 and 1.69. ADPO then beats DPO on HellaSwag only, by 1.31 points [+0.98,
+1.65], and falls 4.58 points behind $gamma$ 1.5 on TruthfulQA [−6.67, −2.54],
where ADPO's lead lies. With one seed at this threshold we state the shape and
not more.

*Preference accuracy runs against the benchmarks.* The arms that gain on the
benchmarks agree less with the held-out labels: DPO favours the chosen answer in
70.0~% of the held-out pairs, DPO on a random subset of 87~% of the pairs in
70.1~%, ADPO at $gamma$ 1.5 in 67.9~% and at $gamma$ 1.0 in 64.0~%. The curves
show when the gap opens. DPO reaches 69.1~% at step 300 of 940 and gains less than
a point after it. ADPO at $gamma$ 1.5 reaches about 68~% at step 200 and stays
there. At $gamma$ 1.0 all three seeds reach 66 to 67~% at step 200 and fall to
64~% by step 500, while the share of pairs they query per batch falls from about
60~% to about 20~%. The three benchmarks test knowledge, common sense and
truthfulness, none of them the preferences ADPO trains on, so the two measures can
part: "DPO's quality" holds on the paper's measure and not on this one. The paper
reports only the benchmarks. We have no explanation yet of why they rise all the same.

*ADPO moves the model much further than DPO, and further does not mean more
points.* The start scores 56.32 on the average. One epoch of DPO with LoRA buys
0.94 points, ADPO buys 2.48 at $gamma$ 1.5 and 2.57 at $gamma$ 1.0, and
`Qwen2.5-1.5B-DPO`, the same start with every weight trained, 2.42. ADPO thus
reaches about what full fine-tuning reaches, where DPO with LoRA falls short of
it, as it does in the paper, 61.60 against 62.80. That suggests that the
pseudo-labels let a LoRA run move further in one epoch, and it does move further:
on the held-out pairs the log-likelihood of the chosen answers falls from the
start by 0.6 nats under DPO, by 14 at $gamma$ 1.5, 52 at $gamma$ 1.0 and 212 at
$gamma$ 0.5, that of the rejected answers by 5.8, 28, 76 and 255. But the lead does
not grow with that distance, as the thresholds above show, and DPO looks settled
rather than cut off: after step 300, with three quarters of the peak
learning rate still to come, its preference accuracy gains less than a point and
its margin grows from 0.41 to 0.52. More of the same DPO thus looks unlikely to
close the gap, though we have not run it. Whether the lead comes from the distance
itself, or from what the pseudo-labels reinforce along the way, these runs cannot
tell.

= Discussion

== Limitations

- *One small model.* A fifth of the paper's size, one dataset, and LoRA on all
  seven projections, 73.9M parameters where PEFT's default would train 8.7M, since
  the paper names no target modules. What fails or holds here need not at 7B.
- *Three seeds.* A bootstrap over three seeds can only draw those three, so it
  understates the spread between seeds; the runs per seed are in the figures.
- *The rule of the second claim* can be triggered by any of three benchmarks, and
  its verdict rests on a bound next to zero.
- *The baseline at 36~% came after the results.* We planned the random subsets at
  the budgets of $gamma$ 1.5, 61~% and 87~%, and added the one at 36~% once the
  first claim held there. And it compares the whole of ADPO with random labels:
  what the query rule adds alone we test only at $gamma$ 1.5, in the second claim.
- *The labels stand in for humans.* UltraFeedback's preferences come from GPT-4's
  ratings, and a query here reads the stored one.
- *No subjective benchmarks.* AlpacaEval and MT-Bench need GPT-4 as the judge; the
  paper leaves them out of its LoRA runs too.

== What we would run next

None of these ran; each costs nights on the one card, at about nine hours a
full run.

- *Label noise*, about 18 hours: DPO and ADPO at $gamma$ 1.5 with chosen and
  rejected swapped in a share of the training pairs, on one seed. If ADPO's lead
  survives labels that carry no information, it does not come from what they
  say. It needs an option the trainer does not have yet.
- *A stronger DPO*, about 18 hours: DPO and ADPO at $gamma$ 1.0 with a learning
  rate of 5e-5, on one seed, against the objection that DPO with LoRA at the
  paper's rate moves too little.
- *$gamma$ 0.5 on seeds 2 and 3*, about 17 hours, to put the floor of the label
  budget on three seeds like every other arm.

== What was easy

- *The algorithm is stated well enough to implement.* Algorithm 2 and equation
  6.4 fix the rule, the margin and the threshold; the only freedom is where in
  TRL to put them.
- *The authors published their code*, so "what does the paper mean here" has
  an answer that is not a guess: `scripts/trainer.py:1058-1071` is the loss,
  and our test checks ours against those fourteen lines bit for bit.
- *The pipeline is not the contribution.* The alignment handbook's DPO script
  and lm-evaluation-harness do the data and the benchmarks, and both are
  documented; a run is one YAML file.
- *The model fits.* A 1.5B model with LoRA on 24 GB means a run is a night, not
  a request for a cluster.

== What was difficult

The command in the authors' README passes `--Gamma=1.3`, which the alignment
handbook's parser drops without a word, so it trains with $gamma = 2.0$, where
the paper reports 1.3 and 1.5. Paper, README and recipes then disagree on
$beta$, the schedule, the epochs and dropout, and the differences are not
presented as alternatives: the recipe for Zephyr-β sets $beta$ 0.01 where the
paper's appendix B says 0.1, and the code's own default of $gamma = 0.9$ is
never reached because the script always passes one.

We could not reproduce the paper's query counts from its code. `neglected`,
the number of pairs outside the threshold, is computed and then dropped, and
the code has no ablation without pseudo-labels, so the query budget of a run
is measurable only after adding the counter ourselves. The headline number is
then stated four ways: "about half" in the abstract, "only one
quarters" in the README, 26 % and 53 % in section 7.2 against the two training
sets, and 52 % in table 3; table 5 lists DPO with 35.7k queries where every
other table gives 62k.

The framework moved underneath the paper. TRL removed the `dpo_loss` hook that
a port of the authors' change would have used, so ADPO now replaces
`_compute_loss`, a private method of about 370 lines, and the pin has to be
exact; the upgrade path is a test that compares the override with TRL's own
DPO loss on a tiny model.

Everything else was waiting: nine hours a run, one run at a time, on the card
that also drives a desktop.

== Communication with original authors

We wrote to the three authors on 28 October 2026, with the group in copy, with
five questions: which $gamma$ their runs used, given that the README's
`--Gamma=1.3` never reaches the trainer; which revision of UltraFeedback they
trained on; how they counted the queries, which the released code does not
log; how the ablation of appendix D.1 treats the pairs it does not query; and
whether the evaluation used a chat template. We have no answer so far.

= Conclusion

At a fifth of the paper's model size ADPO beats DPO on all three benchmarks,
as the paper reports, but not with the labels it reports: 61~% at the paper's
threshold, 36~% one threshold lower. A random 61~% of the pairs comes close to
DPO's quality as well, but a random 36~% does not, so at the threshold where the
claim holds the saving is ADPO's own.
The pseudo-labels carry the lead, and the choice of queries adds a fraction of a
point on one benchmark. The pseudo-labels also cost something the benchmarks do
not show: they widen the model's margins, which is much of why it asks less, and
its implicit reward agrees less with the held-out labels for it. Why the
benchmarks rise all the same is the question this study leaves open.

#bibliography("refs.bib", style: "apa")
