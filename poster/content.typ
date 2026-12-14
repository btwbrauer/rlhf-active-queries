// The poster's words and the names of its figures, for layout.typ to draw
// and arrange and poster.typ to style. Change wording here.
//
// The poster is a storyboard. Panels A to C set the scene: where preference
// training sits among the steps of training a chat model, what one label is,
// and why labels are dear. Panels D to F show ADPO's idea: the model guesses
// first and asks a person only when it is unsure. Then come the result, where
// it comes from and the twist. Every term is shown as a picture before it
// gets its name, and no panel says more than two short sentences.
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

// The answer, under the title: the setting and the result in plain words,
// so that a visitor understands it before reading anything else.
#let answer = [
  Chatbots learn which style of answer people prefer from human labels, which
  are costly. \
  Letting the model label what it is sure about cut the labels to 61 %, in
  our own test to 36 %.
]

// The four parts, one per speaker, named on the tabs down the left edge.
#let parts = ([The setting], [The idea], [The result], [Why])

// The three steps of training a chat model, for panel A. The poster is
// about the last one.
#let stages = (
  ([Read a lot of text], [learns language and facts]),
  ([Practise dialogues], [learns to chat]),
  ([Compare two answers], [learns what people prefer]),
)
#let here = [our focus]

// The example the storyboard follows. It is made up, and says so. Both
// answers are true: preference training decides which one serves the person
// better, while the facts come from the earlier steps.
#let example = (
  prompt: [Why is the sky blue? Keep it simple.],
  a: [Sunlight contains every colour. Air scatters blue light more than red,
    so blue reaches you from all over the sky.],
  b: [Rayleigh scattering: intensity goes with λ#super[−4], so short
    wavelengths dominate the diffuse sky radiance.],
  note: [for example],
)

// Panels A to F: the heading, then at most two short sentences.
#let panels = (
  a: (
    head: [A chat model learns in three steps],
    body: [After steps 1 and 2 the model knows its facts. \
      Step 3 shapes _how_ it answers: clear, helpful, polite.],
  ),
  b: (
    head: [Step 3: a person picks one answer],
    words: (prompt: [prompt], a: [answer A], b: [answer B]),
    stamp: [Label: A],
    body: [Both answers are true, but A keeps it simple. In our data, GPT-4
      gives the labels in place of a person #ref-mark("5").],
  ),
  c: (
    head: [Every label costs time and money],
    count: [60,112 pairs],
    stamp: [Label: B],
    cost: [60,112 labels],
    body: [The usual method, *DPO* (direct preference optimization)
      #ref-mark("2"), needs a label for every pair. \
      Could the model label some pairs itself?],
  ),
  d: (
    head: [ADPO: the model guesses first],
    body: [In *ADPO* (active DPO) the model first picks the answer it
      prefers. Its *margin* _m_ says how sure it is.],
    mark: [this pair: _m_ = +0.4],
    left: [prefers B],
    right: [prefers A],
    sure-b: [sure: B],
    unsure: [unsure],
    sure-a: [sure: A],
  ),
  e: (
    head: [Only unsure pairs go to a person],
    ask: (value: [_m_ = +0.4], stamp: [Label: A], who: [asks a person]),
    guess: (value: [_m_ = −3.1], stamp: [Own guess: B], who: [asks nobody]),
    body: [If sure, the model keeps its own guess, a #box[*pseudo-label*]. The
      threshold γ sets the width of the unsure zone; the paper uses 1.5.],
  ),
  f: (
    head: [ADPO trains on labels and guesses],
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
    body: [A person labels only pairs 1 and 3; the model's guesses fill in the
      rest. Nobody checks them: in pair~4, a person would have said B.],
  ),
)

// What the paper claims and what we ran, one strip. Each claim says where
// on the poster its verdict is.
#let claims = (
  (
    [Claim 1: half the labels suffice],
    [ADPO matches DPO with at most 50#sym.space.nobreak% of the labels
      #ref-mark("1").],
    [→ verdict in part 3],
  ),
  (
    [Claim 2: the guesses do the saving],
    [Picking which pairs to ask about adds nothing on its own.],
    [→ verdict in part 4],
  ),
)
#let setup = (
  [What we ran],
  [Qwen2.5-1.5B with LoRA #ref-mark("3"),#ref-mark("4") on 60,112 pairs from
    UltraFeedback #ref-mark("5"),#ref-mark("6"), scored on ARC, HellaSwag and
    TruthfulQA #ref-mark("7")–#ref-mark("9"). 22 runs on one RTX 3090, 3 per
    setting, 1 at γ~=~0.5. New in our study: DPO on equally many labels,
    picked at *random*.],
)

// The result.
#let result = (
  head: [With 36 % of the labels ADPO beats DPO. At the paper's setting it needs 61 %.],
  caption: [
    Each point is one way of training, scored on three benchmarks and averaged
    over three runs, γ = 0.5 over one. Bars: 95 % intervals #ref-mark("10"). Only γ = 1.5 is the
    paper's setting; γ = 1.0 and 0.5 are our own, exploratory runs. A
    published, fully fine-tuned DPO model scores +1.5 #ref-mark("11"). Claim 1
    also requires ADPO not to fall behind DPO on any single test.
  ],
)

// Where the lead comes from, and the twist.
#let gain = (
  head: [The guesses bring the lead, not the choice of pairs],
  caption: [Tested at the paper's threshold, γ = 1.5. Lines: 95 % intervals.],
  verdict: [Claim 2 narrowly fails:],
  body: [choosing pairs adds nothing clear on average, but 0.13 points on
    HellaSwag [+0.003, +0.26]: enough to break our strict rule.],
)
#let twist = (
  head: [Twist: the guesses make the model bolder, not wiser],
  caption: [After training, on pairs the model never saw, against their labels.],
  body: [It grows surer of itself but agrees less with the labels, and wrong
    guesses like pair~4 stay uncorrected. Why benchmark scores rise anyway is
    our open question.],
)

// What we had to do to reproduce the paper at all.
#let reproduced = (
  head: [What reproducing took],
  items: (
    [*We rebuilt ADPO* in TRL #ref-mark("12"), Hugging Face's library for
      preference training. Our loss matches the authors' code exactly.],
    [*The released code does not count label requests* #ref-mark("13"). We
      added a counter and a run without pseudo-labels.],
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
