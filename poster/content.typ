// The poster's words and the names of its figures, for layout.typ to draw
// and arrange and poster.typ to style. Change wording here.
//
// The poster is a storyboard. Six panels, A to F, follow one pair of answers
// from a person's label through DPO to ADPO's decision and to the data ADPO
// trains on; then come the result, where it comes from and the twist. Every
// term is shown as a picture before it gets its name, every panel's heading
// is a full statement, and no panel says more than two short sentences.
// Every number here is in `just numbers` and the report.

#let ref-mark(ids) = text(size: 0.72em, "[" + ids + "]")
#let title = [Fewer labels, same quality?]
#let subtitle = [
  Reproducing _Reinforcement Learning from Human Feedback with Active Queries_
  #ref-mark("1")
]
#let authors = ([Björn Brauer], [Simon Klipp], [Tim Schmid], [Timon Leupp])
#let affiliation = [Reinforcement Learning, University of Zurich, autumn 2026]
#let address = "github.com/btwbrauer/rlhf-active-queries"
#let qr-label = [Report, code and all 22 runs]

// The answer, in one line under the title.
#let answer = [
  Yes, with 36 % of the labels. But not at the paper's setting, and thanks to
  the model's own guesses.
]

// The four parts, one per speaker, named on the tabs down the left edge.
#let parts = ([The question], [How ADPO decides], [The result], [Why])

// The example the storyboard follows. It is made up, and says so.
#let example = (
  prompt: [Why is the sky blue?],
  a: [Air scatters sunlight. Blue light scatters the most, so blue reaches us
    from the whole sky.],
  b: [The sky mirrors the colour of the sea.],
  note: [illustrative example],
)

// Panels A to F: the heading, then at most two short sentences.
#let panels = (
  a: (
    head: [One training example: a prompt and two answers],
    words: (prompt: [prompt], a: [answer A], b: [answer B]),
  ),
  b: (
    head: [A label: a person says which answer is better],
    says: [A is better.],
    stamp: [Label: A],
    body: [Every label costs a person's time. In our data, as in the
      paper's, GPT-4 stands in for the person #ref-mark("5").],
  ),
  c: (
    head: [DPO asks a person about every pair],
    count: [60,112 pairs],
    stamp: [Label: B],
    cost: [60,112 labels],
    body: [*DPO*, direct preference optimization #ref-mark("2"), then makes
      the better answer of every pair more likely.],
  ),
  d: (
    head: [ADPO, active DPO, lets the model look first],
    body: [The *margin* _m_ says how strongly the model itself prefers one
      answer. Near zero, it is unsure.],
    mark: [this pair: _m_ = +0.4],
    left: [prefers B],
    right: [prefers A],
    sure-b: [sure: B],
    unsure: [unsure],
    sure-a: [sure: A],
  ),
  e: (
    head: [Unsure? Ask a person. Sure? Keep its own guess],
    ask: (value: [_m_ = +0.4], stamp: [Label: A], who: [asks a person]),
    guess: (value: [_m_ = −3.1], stamp: [Own guess: B], who: [asks nobody]),
    body: [The own guess is a *pseudo-label*. The threshold γ sets how wide
      the unsure zone is; the paper uses γ = 1.5.],
  ),
  f: (
    head: [So ADPO trains on a mix of labels and guesses],
    columns: ([pair], [margin _m_], [unsure? \ |_m_| ≤ γ = 1.5], [trains on], [who says so]),
    rows: (
      ([1], [+0.4], true, [A is better], true),
      ([2], [−3.1], false, [B is better], false),
      ([3], [−0.9], true, [B is better], true),
      ([4], [+2.6], false, [A is better], false),
    ),
    yes: [yes: ask],
    no: [no],
    person: [a person],
    model: [own guess],
    wrong: [Pair 4: a person would have said B. Nobody checks a guess.],
    body: [Four made-up pairs: two labels asked for, two saved.],
  ),
)

// What we tested and what we ran, one strip.
#let claims = (
  (
    [Claim 1: half the labels are enough],
    [ADPO reaches DPO's quality with at most 50#sym.space.nobreak% of the
      labels #ref-mark("1").],
  ),
  (
    [Claim 2: the guesses do the saving],
    [Choosing which pairs to ask about adds nothing to it.],
  ),
)
#let setup = (
  [What we ran],
  [Qwen2.5-1.5B with LoRA #ref-mark("3"),#ref-mark("4") on 60,112 pairs from
    UltraFeedback #ref-mark("5"),#ref-mark("6"), scored on ARC, HellaSwag and
    TruthfulQA #ref-mark("7")–#ref-mark("9"). 22 runs, 3 per setting
    but 1 at γ = 0.5, one RTX 3090. Our control, which the paper never ran: DPO on as many labels,
    picked at *random*.],
)

// The result.
#let result = (
  head: [With 36 % of the labels ADPO beats DPO. At the paper's setting it needs 61 %.],
  caption: [
    Each point is one way of training, scored on three benchmarks and averaged
    over three runs, γ = 0.5 over one. Bars: 95 % intervals #ref-mark("10"). Only γ = 1.5 is the
    paper's setting; γ = 1.0 and 0.5 are our own, exploratory runs. A
    published, fully fine-tuned DPO model scores +1.5 #ref-mark("11").
  ],
)

// Where the lead comes from, and the twist.
#let gain = (
  head: [The guesses bring the lead, not the choice of pairs],
  caption: [Lines: 95 % intervals. All runs share the model, the data and the settings.],
  body: [Claim 2 holds in substance. By our strict rule it narrowly fails:
    on HellaSwag the choice of pairs alone adds 0.13 points [+0.003, +0.26],
    just more than nothing.],
)
#let twist = (
  head: [Twist: the guesses make the model bolder, not wiser],
  caption: [After training, on pairs the model never saw, against their labels.],
  body: [A wrong guess is never corrected, as for pair 4 in panel F. Benchmark
    scores rise all the same. Why is our open question.],
)

// What we had to do to reproduce the paper at all.
#let reproduced = (
  head: [What reproducing took],
  items: (
    [*We rebuilt ADPO* in TRL #ref-mark("12"), Hugging Face's library for
      preference training. Our loss matches the authors' code exactly.],
    [*The authors' code does not count labels* #ref-mark("13"), so the
      paper's main number cannot be checked with it. We added the counter
      and the run without pseudo-labels.],
  ),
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


#let fig-answer = "/figures/poster-answer.svg"
#let fig-gain = "/figures/poster-gain.svg"
#let fig-twist = "/figures/poster-twist.svg"
