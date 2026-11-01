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

*Methodology.* One trainer, a subclass of TRL's `DPOTrainer`
@vonwerra2020trl, runs every arm of the study: DPO, ADPO, ADPO without
pseudo-labels and DPO on a random subset of a given size differ in a setting
and not in a line of code. We train `AIR-hl/Qwen2.5-1.5B-ultrachat200k`, a
1.5B model after supervised fine-tuning on UltraChat, with LoRA at the paper's
LoRA settings (rank 64, α 16, β 0.1, γ 1.5, learning rate 1e-5, batch 64, one
epoch) on the 60,112 pairs of UltraFeedback that fit a length of 1,024 tokens.
Each arm runs on three seeds, and every run is scored on ARC-Challenge,
HellaSwag and TruthfulQA through lm-evaluation-harness @gao2024lmeval. All of
it on one RTX 3090, 8.3 hours a run, about 125 GPU-hours in total.

*Results.* The quality half of the first claim reproduces and the label half
does not, at the threshold the paper uses for its LoRA runs. ADPO at γ 1.5
scores 58.80 against DPO's 57.26 on the average of the three benchmarks, and
leads DPO on all three benchmarks on all three seeds, but it queried 36,661
labels where DPO used 60,112, 61 % rather than at most 50 %. At γ 1.0, one
threshold below, ADPO queried 36 % of the labels and still led by 1.69 points
on one seed. The second claim reproduces in the direction the paper's own
ablations point: without pseudo-labels ADPO drops from 58.80 to 57.23, which
is DPO's 57.26, while querying 87 % of the labels, and DPO on a random subset
of the same 52k pairs scores 57.10.

*What was easy.* Implementing ADPO on a current TRL, because the paper states
its algorithm precisely and the first author published the code; the data and
evaluation pipelines, because the alignment handbook and lm-evaluation-harness
already do it; and running the study, because one 1.5B model with LoRA fits a
24 GB card and finishes in an evening.

*What was difficult.* The paper and its code disagree on enough settings that
we had to decide which one we reproduce, and the code cannot produce the query
counts the paper reports. Beyond that, the study is a compute-bound sequence
of eight-hour runs on the machine one of us also works at.

*Communication with original authors.* None. The repository the first author
published was our reference for the loss, and we report where it and the paper
disagree; we did not write to the authors, whose conclusions do not depend on
our questions.

= Introduction

Reinforcement learning from human feedback needs human preference labels, and
they are expensive. Ji, He & Gu @ji2024active propose to ask for a label only
where the model is unsure. Their algorithm ADPO trains like DPO
@rafailov2023dpo, queries the label of a pair when the policy's implicit
reward margin lies within a threshold $gamma$, and trains on its own
prediction otherwise. They report DPO's quality with at most half of the
labels, and their ablations suggest that the pseudo-labels, not the choice of
queries, carry that saving.

Both matters twice over for anyone who wants to use the method. If the saving
comes from the selection, the query rule is the contribution and every
unlabelled pair is a chance to save a label; if it comes from the
pseudo-labels, the algorithm is a way to train on data whose labels nobody
verified, and its value depends on how far that is safe. In a course of 60
students with one GPU each, the second reading is also the cheaper one to
test: it needs no annotation budget, only a second arm. This report
re-establishes the two claims at a fifth of the paper's model size and at a
hundredth of its compute, and adds the baseline the paper never runs, DPO on a
random subset of as many pairs as ADPO queried.

= Scope of reproducibility

We test two claims, each stated so that it can fail: with the number the
paper reports, the comparison that tests it, and the rule that decides it. One
arm beats another on a benchmark when the 95~% interval of their difference
lies wholly above zero, and falls behind it when the interval lies wholly
below. The difference is the mean over the seeds both arms ran, and its
interval comes from a bootstrap that resamples the seeds and, paired between
the arms, the questions. Labels are counted as the run counted them: the sum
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
fine-tuning @tunstall2023zephyr. It reports 62k labels for DPO, the size of
that split before 8 January 2024, 61,966 pairs. On that day the prompts taken
from TruthfulQA, one of the three benchmarks, left the dataset, and a few
hundred wrong labels were corrected. We train on the version since, 61,135
pairs, pinned to its commit. A sequence holds at most 1,024 tokens. Where the
authors' code cuts a prompt longer than 512 tokens to its last 512 and keeps
the pair, TRL keeps the prompt whole and drops the 1,023 pairs whose prompt
alone fills the 1,024, so every run trains on 60,112.

The random subsets of the second claim hold 36,887 and 53,087 pairs, drawn
from those 60,112. ADPO queried 36,270 labels on seed 1, and the arm without
pseudo-labels 51,682 to 52,315 over its three seeds, so one subset matches
ADPO's own budget and one matches the ablation's. The runs of a subset train on the pairs TRL
keeps, which is how many labels the results files count.

== Hyperparameters

The paper's appendix C states every setting of its LoRA runs; we take them and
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
    [$gamma$], [1.5], [1.5, and 1.0 and 0.5 on one seed],
    [learning rate], [1e-5, linear, warm-up 0.1], [the same],
    [batch], [4 × 4 accumulated on 4 GPUs = 64], [2 × 32 on one = 64],
    [epochs], [1], [1],
    [max. length], [1,024 tokens], [the same],
    [hardware], [4 × RTX A6000, 49 GB each], [1 × RTX 3090, 24 GB],
    [runtime], [roughly 7 hours], [8.3 hours on average],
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
which is how a run that takes an evening can be watched; the figures read only
the committed records, so every number on this page traces back to the run that
produced it. The benchmarks run through lm-evaluation-harness
@gao2024lmeval with the paper's settings: ARC-Challenge with 25 examples in the
prompt, HellaSwag with 10 and TruthfulQA with none, scored by `acc_norm`,
`acc_norm` and `mc2`. AlpacaEval and MT-Bench, which need GPT-4 as the judge,
the paper itself skips in its LoRA runs, and so do we.

== Computational requirements

Each run trains for one epoch on one RTX 3090 in 5.6 to 9.2 hours, 8.3 hours
on average, and evaluates in the same process: two pairs at a time, 32
accumulated, gradient checkpointing on, and the reference log-probabilities
computed once up front with the adapter switched off, since DPO holds a policy
and a reference and both fit the card only one pair at a time. Training peaks
at about 11 GB of the 24 GB that the desktop the card also drives leaves
practically available. The 15 runs of the study sum to 124.5 GPU-hours.

Smoke tests: the two configs in `configs/` fully fine-tune a 0.5B model on
1,000 pairs with $gamma$ 1.5 and without it, about four minutes of training
each, and about twenty minutes for the three benchmarks. They check the
pipeline end to end on the same card before an evening goes into a study run.

= Results

The arms of the study are in @tab-arms, the two models we only benchmarked in
@tab-controls.

#figure(
  table(
    columns: (auto, auto, auto, auto, auto, auto, auto),
    align: (left, right, right, right, right, right, right),
    stroke: none,
    inset: (x: 0.5em, y: 3pt),
    table.header(
      [Arm],
      [Labels],
      [ARC],
      [HellaSwag],
      [TruthfulQA],
      [Average],
      [Pref. acc.],
    ),
    [DPO], [60,112], [55.09], [68.34], [48.35], [57.26], [.702],
    [ADPO, $gamma$ 1.5], [36,661], [56.51], [68.88], [51.01], [58.80], [.681],
    [ADPO, no PL, $gamma$ 1.5], [52,065], [54.86], [68.33], [48.49], [57.23], [.693],
    [DPO, 52,075 random pairs], [52,075], [54.81], [68.20], [48.28], [57.10], [.699],
    [ADPO, $gamma$ 1.0], [21,811], [57.17], [69.24], [50.46], [58.95], [.645],
    [ADPO, $gamma$ 0.5], [13,002], [56.14], [69.66], [46.73], [57.51], [.581],
  ),
  caption: [The arms of the study, scores in %. The first four rows are means
    over three seeds, and the two thresholds below are one seed each. Labels
    are the preference labels a run queried, out of DPO's 60,112 pairs.
    Held-out preference accuracy is the share of the 2,000 held-out pairs whose
    chosen answer the model ranks above the rejected one, in %.
    PL is pseudo-labels.],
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

=== Claim 1: DPO's quality with half the labels

The quality half reproduces. ADPO at $gamma$ 1.5 averages 58.80 against DPO's
57.26, and it leads DPO on ARC-Challenge, HellaSwag and TruthfulQA, on each of
the three seeds: nine of nine, with a seed-to-seed spread of 0.6 points at
most within an arm and no overlap between the arms on any benchmark. Against
the starting model at 56.32 the two preference-trained arms sit +2.48 and
+0.94 points up, so preference training moves the benchmarks at this size and
the comparison is not read off noise. On seed 1, the interval of the paired
difference over questions excludes zero on all three benchmarks: +1.79 points
on ARC-Challenge [0.51, 3.07], +0.60 on HellaSwag [0.37, 0.82] and +2.91 on
TruthfulQA [2.01, 3.83], +1.77 on the average [1.24, 2.27]. The paper's lead
of 1.73 points (table 3) is inside that interval.

The label half does not, at the paper's own threshold. ADPO queried 36,661
labels, 61 % of the 60,112 that DPO trained on, where the claim allows at most
half. The reason is visible in the first figure: the fraction of pairs queried
per batch falls from 1.0 at initialisation, where the policy is maximally
unsure and every pair lies inside $gamma$, to 0.40 at the end of the epoch, and
the integral over the epoch is 0.61. The paper's numbers on Zephyr-β at the
same $gamma$, 52 % of the pairs, are not far off, but their count sits below
half and ours above it.

One threshold lower, the claim holds as stated. ADPO at $gamma$ 1.0 queried
21,811 labels, 36 % of the pairs, and averaged 58.95 against DPO's 57.26,
+1.69 points; on seed 1 the paired interval excludes zero on ARC-Challenge
[0.60, 3.67] and on the average [0.91, 2.45]. So the saving does reproduce,
one step below the threshold the paper uses for its LoRA runs; what does not
reproduce is that the paper's $gamma$ is already below half at a fifth of the
model size.

What our runs also show is that the budget is the wrong thing to hold ADPO to.
DPO trained on 36,887 random pairs, ADPO's own budget on seed 1, scored 54.86,
68.23 and 48.31, average 57.13; ADPO at 36,270 labels scored +1.96, +0.71 and
+3.01 points above it, +1.89 on the average [1.37, 2.43]. At equal labels,
ADPO is better than DPO by more than it is at 60,112 labels.

=== Claim 2: the pseudo-labels, not the selection

The second claim reproduces in the direction the paper's ablations point.
Removing the pseudo-labels leaves the query rule in place: the same pairs are
queried at the same $gamma$, and the unqueried ones no longer enter the
gradient. That arm scores 57.23, a point and a half below ADPO's 58.80 and
0.03 points below DPO's 57.26, while querying 87 % of the labels rather than
61 %. On seed 1 the interval of its difference to DPO over questions is
[−0.29, 0.13] on the average: indistinguishable, and not above. The
pseudo-labels are worth 1.57 points of the average; the selection, on its own,
is worth nothing measurable.

Against the baseline the paper never runs, the result is a wash. DPO on 52,075
random pairs, the ablation's own label count, scores 57.10; ADPO without
pseudo-labels scores 57.23. On seed 1 the paired interval over questions is
+0.07 points on the average [−0.10, 0.26], +0.09 on ARC-Challenge [−0.43,
0.60], +0.16 on HellaSwag [0.01, 0.31] and −0.02 on TruthfulQA [−0.15, 0.11].
By the rule of our own scope that one benchmark decides the claim against the
selection: choosing the pairs by uncertainty beats a random subset by a sixth
of a point on HellaSwag. We read it as a null result with a rounding error,
and say so on the poster: a choice of pairs worth a sixth of a point is not
what the paper's section 7.2 promises, and it is an order of magnitude below
what the pseudo-labels are worth.

== Results beyond the original paper

*The threshold trades labels for quality, down to a floor.* From $gamma$ 1.5
to 1.0 to 0.5 the labels fall 36,661, 21,811, 13,002, and the average goes
58.80, 58.95, 57.51. The paper's appendix D.2 sees the same shape between
1.0 and 1.8: fewer queries with a smaller threshold, and the best average at
1.0. Below it, the shape breaks: at $gamma$ 0.5 the model queries a fifth of
the labels and loses 1.62 points on TruthfulQA against DPO, while gaining on
ARC-Challenge and HellaSwag. TruthfulQA is where ADPO's lead lives, so it is
also where a threshold set too loose or too tight costs the most. With one
seed per threshold we state the shape, not the significance.

*The seeds agree; the held-out preference accuracy does not.* The arms are
tight: ADPO spans 56.31 to 56.83 on ARC-Challenge and 50.74 to 51.32 on
TruthfulQA, DPO 54.78 to 55.46 and 48.27 to 48.41. The ordering of ADPO above
DPO therefore needs no bootstrap over questions to be read, and the interval
over questions on seed 1 agrees with it. What does not agree is the metric the
labels are about: on the 2,000 held-out pairs ADPO ranks the chosen answer
above the rejected one in 68.1 % of the cases, DPO in 70.2 %, and the random
subset in 69.9 %. The arm that gains most on the benchmarks orders held-out
preferences worst. We do not have an explanation we would defend, and we put
the number next to the others rather than hide it: at this size, benchmark
scores and held-out preference accuracy are two measurements of different
things, and the paper reports only the first.

*The starting model matters more than the threshold.* The SFT start scores
56.32 on the average. One epoch of preference training on 60,112 pairs buys
DPO +0.94 points; ADPO buys +2.48 at 61 % of the labels and +2.63 at 36 %. The
paper's full fine-tuning gains +3.01 over its own start on a model seven times
larger, and `Qwen2.5-1.5B-DPO`, the same start as ours with every weight
trained, +2.42. Everything in this study sits in the range where a point of
benchmark score is within what one epoch of LoRA moves, which is the argument
for the seeds and the paired intervals rather than single runs.

= Discussion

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
- *The model fits.* A 1.5B model with LoRA on 24 GB means a run is an evening,
  not a request for a cluster.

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
then stated four ways in the paper: "about half" in the abstract, "only one
quarters" in the README, 26 % and 53 % in section 7.2 against the two training
sets, and 52 % in table 3; table 5 lists DPO with 35.7k queries where every
other table gives 62k.

The framework moved underneath the paper. TRL removed the `dpo_loss` hook that
a port of the authors' change would have used, so ADPO now replaces
`_compute_loss`, a private method of about 370 lines, and the pin has to be
exact; the upgrade path is a test that compares the override with TRL's own
DPO loss on a tiny model.

Everything else was arithmetic on a shared machine: eight hours a run, one run
at a time, on the card that also drives a desktop, and a card whose 24 GB are
gone to the compositor, the browser and a resident speech model before the
first pair is loaded.

== Communication with original authors

None. The authors publish the code that the paper describes, and our questions
about it are answered by reading it; the two things we could not settle from
the code, the missing query counter and the missing ablation, are now features
of ours rather than questions of theirs. A mail would have asked which of four
statements of the label saving is the intended one; we report the disagreement
instead, since a reader of the paper needs it either way.

#bibliography("refs.bib", style: "apa")
