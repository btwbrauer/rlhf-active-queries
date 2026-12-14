# Poster session, 15 December 2026

How the four of us present the poster: a 60-second pitch, a walkthrough of three and a half minutes split into one segment per person, the questions we expect with who takes each, and a one-page cheat sheet. Every number here is the report's (`report/main.tex`), computed from `results/` by `just numbers`; where a number is open in the proofreading pull request, the note says so.

The session, as announced on OLAT on 7 and 9 December: the afternoon session starts at 16:00 in the entrance hall of BIN-0-K.02 and lasts about two hours. At least three teaching assistants visit us one after the other, about 10 minutes each: a pitch of 3 to 5 minutes, then their questions. All four of us stay at the poster the whole time; attendance is mandatory to pass the course. What counts is the clarity of the presentation and the rigour and clarity of the answers. The poster is A0 portrait and is brought along, not sent in beforehand.

Order of the walkthrough: Björn opens, Timon explains the method, Simon the main result, Tim the controls and the twist, Björn closes. The segments split the story for the session; who did what in the project is in the report's Member Contributions.

## 1. The 60-second pitch

Anyone of us can give this one, alone, to a visitor in passing.

> To teach a chatbot what people prefer, a person compares two answers and says which is better. Each verdict is one label, and labels are expensive.
>
> DPO, the usual method, needs a label for every pair. The paper's method, ADPO, asks only when the model is unsure, and otherwise trains on its own guess. The paper claims the same quality with at most half of the labels.
>
> We rebuilt it, trained a small model, and added a control: plain DPO on a random part of the labels.
>
> At the paper's setting the answer is no: it wins, but asks for 61 percent of the labels. One step lower, in an exploratory run, it asks for 36 percent and still wins. A random 36 percent falls behind.
>
> The gain comes from the model's own guesses, not from choosing which pairs to ask. The twist: the guesses make it more confident, but it agrees less often with the labels.

## 2. The walkthrough, along the poster

The poster is a storyboard. Four numbered parts run down its left edge, one per speaker, and its drawn panels carry the letters A to F: part 1, *The setting* (panels A to C); part 2, *The idea* (panels D to F and the strip with the two claims and what we ran); part 3, *The result* (the main figure); part 4, *Why* (the two bars and the twist). Each segment is about 35 to 45 seconds, counted at 150 words a minute. Three habits hold for everyone: point first and speak second; read no formula aloud and say "threshold gamma", never just "gamma", because in the course γ is the discount factor; end on the handover sentence word for word, so the next person knows their cue.

### Segment 1, Björn: the setting (part 1, panels A to C, the answer line)

Points to step 3 in panel A, then the two answers and the stamp in panel B, then the pile in panel C. At "Our answer is here", the dark line under the title.

> A chat model learns in three steps. First it reads a lot of text, then it practises dialogues. By then it knows its facts. The last step, the one this poster is about, teaches it how people like to be answered.
>
> Here is one prompt and two answers. Both are true, but a person says A fits the question better. That verdict is one label.
>
> To teach a language model what people prefer, you need many of these. DPO, the usual method, needs a label for every one of 60,112 pairs.
>
> The paper we reproduced, by Ji, He and Gu, says half of them are enough. Its method, ADPO, only asks when the model is unsure.
>
> So our question was: fewer labels, same quality? Our answer is here: letting the model label the cases it is sure about cut the labels needed to 61 percent, and in our own, exploratory test to 36 percent.

**Handover:** "Timon will show you how ADPO decides when to ask."

### Segment 2, Timon: how ADPO decides, and what we ran (part 2, panels D to F, the strip)

Points to the meter in panel D: first the pointer, then the yellow zone. Then the two rows of panel E, the person first. At "Look at this row", pair 4 in panel F. Then Claim 1, Claim 2 and *What we ran* in the strip.

> For every pair, the model already leans towards one answer. That leaning is one number, the margin.
>
> Here it is on a line. The middle is the unsure zone, and the threshold gamma sets its width.
>
> Inside the zone, the model asks a person. Outside, nobody is asked, and the model's own guess becomes the label. That is a pseudo-label.
>
> Look at this row: the guess is wrong, and nobody finds out.
>
> The paper claims two things. One: DPO's quality with at most half of the labels. Two: the saving comes from the pseudo-labels, not from choosing which pairs to ask.
>
> We tested both: one small language model, 60,112 pairs, 22 runs.

**Handover:** "Simon will show you what came out."

### Segment 3, Simon: the main result (part 3, the main figure)

Points to the two axes, then DPO's point at 100 % on the zero line, ADPO at 61 %, the dashed line at half of the labels, ADPO at 36 % in the green corner.

> This figure is our main result. Left to right is the share of labels asked for. Bottom to top is the score, compared with DPO.
>
> The score is the average of three benchmarks. DPO, with all labels, sits at zero.
>
> At the paper's setting, ADPO is 1.5 points above DPO. But it asked for 61 percent of the labels. That is more than half, so the first claim fails there.
>
> One step lower, at threshold 1.0, it asked for 36 percent and is 1.6 points ahead. That run is exploratory: we added it after the first results.

**Handover:** "But is it hard to do well with fewer labels? That is the control Tim will show you."

### Segment 4, Tim: the control, where the lead comes from, and the twist (main figure, part 4)

Points to the blue point *DPO on a random 36 %* in the main figure and the arrow up to ADPO. Then the two bars in part 4, the long one first. Then the twist: the rising bars, then the falling ones.

> First, the control the paper never ran: plain DPO on a random 36 percent of the labels. It falls behind DPO, while ADPO with 36 percent is ahead.
>
> Where does the gain come from? Training on its own guesses adds 1.57 points. Choosing which pairs to ask adds 0.13.
>
> That 0.13 is tiny, but just above zero. So by our strict rule the second claim narrowly fails. In substance it holds.
>
> The twist. The model's mean margin grows from 0.5 to 4.4: it gets more confident. But its agreement with unseen labels falls from 70 to 59 percent.
>
> It asks less because it is bolder, not wiser.

**Handover:** "Björn will wrap up with what this means."

### Segment 5, Björn: the close (the answer line, *What reproducing took*, QR code)

Points to the answer line again. At the last sentence, the QR code. Then looks at the visitor and waits.

> So, back to the question: fewer labels, same quality?
>
> Yes, with 36 percent of the labels, in an exploratory run. At the paper's own setting it needs 61 percent, so there the claim fails.
>
> And the gain comes from the model's own guesses, not from choosing the questions. Those guesses make it more confident, but it agrees less often with the labels.
>
> Why the benchmark scores still rise is our open question.
>
> The code and the records of all 22 runs are behind this QR code. What would you like to know more about?

If a visitor stays, the person whose segment their question touches takes it (section 3). The others join in only to add what is missing, in one sentence.

## 3. Questions we expect

Who takes it is in brackets; anyone can start, the owner adds. The hard ones come first.

1. **"So Claim 2 fails?"** (Tim) Formally, yes, narrowly. Our rule, fixed before the deciding runs, rejects it if ADPO without pseudo-labels beats the random subset on any of the three benchmarks. It does on HellaSwag by 0.13 points, with the interval's lower end at +0.003, and it is ahead on all three seeds there. The bound stays at +0.003 whatever seed the bootstrap itself uses. On ARC and TruthfulQA it doesn't. In substance the claim holds: the pseudo-labels add 1.6 points, the query rule a quarter of that on one benchmark. So we reject the strict form, "the choice of queries adds nothing", and support the main part.

2. **"By your 50 % rule, the paper's own LoRA run fails too."** (Simon) Yes: 32k of 62k pairs is 51.6 %. We took "at most half" from the paper's own headline, so the rule is theirs, not one we tightened. Their run misses by 1.6 percentage points; ours at γ = 1.5 misses by 11. At γ = 1.0 we pass with 36 %.

3. **"Your random subsets train for fewer steps. Isn't that unfair?"** (Tim) They do: at the 36 % budget about 340 optimizer steps instead of 940. That's what "fewer labels" means for DPO, since every label is a pair it trains on; ADPO still runs all 940 steps because it trains on its guesses too. So the comparison is ADPO as a whole against DPO with the same labels. Two things limit the worry: at 61 %, with about 570 steps, random is statistically indistinguishable from full DPO; and ADPO without pseudo-labels also runs all 940 steps and gains nothing. (This limitation is being added to the report.)

4. **"You only tested the pseudo-labels at one threshold."** (Tim) Right, the ablation without pseudo-labels ran at γ = 1.5 only, so "the pseudo-labels carry the lead" is measured there. At γ = 1.0 we compare ADPO as a whole with random labels. Given how strongly the lower thresholds lean on pseudo-labels (64 % of pairs are not queried at γ = 1.0), we'd expect the same, but we haven't measured it.

5. **"Why DPO and not PPO?"** (Timon) Because ADPO is DPO-based: the paper's practical method modifies DPO's loss. The "PPO" in the paper's theory algorithm, APPO, is a proximal update in a bandit model, not the PPO pipeline. Classic RLHF with PPO would also need a reward model and online sampling, four models in memory, which doesn't fit one 24 GB GPU.

6. **"What did it cost?"** (Björn) One RTX 3090. A full run is 7.5 hours of training, 1.2 hours of evaluation, plus reference log-probabilities once per seed. 22 runs, about 180 GPU-hours, two weeks of nights. ADPO is not cheaper to train than DPO: it still passes every pair through the model to decide whether to ask. It saves labels, not compute.

7. **"Isn't ADPO then just DPO with extra steps?"** (Timon) Almost, and that's revealing. Where the model is confident and right, its guess equals the label, so the update is exactly DPO's. It differs only where the model is confident and wrong: there it trains towards the answer the label rejected and reinforces its own mistake. That fits the drop in preference accuracy we see. It follows from the loss; we did not log how many pairs fall there.

8. **"How do you know your implementation is right?"** (Björn) Two tests. Without a threshold, our trainer reproduces TRL's own DPO loss. With one, our loss matches the authors' fourteen lines bit for bit, edge cases included. The TRL version is pinned exactly, because we override a private method.

9. **"Why do you get 61 % and the paper 52 %?"** (Björn) We can't say for sure. γ is an absolute margin, and how fast margins grow past it depends on the model and the adapter, both different from theirs. We also train on the corrected UltraFeedback. The authors' code throws away the query count, so their 52 % can't be re-derived from it. We wrote to the authors on 28 October; no answer yet.

10. **"Did you pick γ = 1.0 because it worked?"** (Simon) That's why we call it exploratory. Our primary test is the paper's γ = 1.5, and there Claim 1 fails. γ = 1.0 and 0.5 we ran after the first results, as a sensitivity analysis of the label budget, and the random subset at γ = 1.0's budget we added once Claim 1 held there. What speaks for 1.0: it is the paper's own smallest threshold and the best-scoring one in its sweep (appendix D.2), not a value we found by searching.

11. **"What does an interval above zero mean?"** (Simon) For two configurations we take the score difference on every question and every seed. A bootstrap redraws seeds and questions 100,000 times, paired, so both see the same questions. If 95 % of those redrawn differences lie above zero, we say "beats". It's a strict rule: three seeds can't capture all seed-to-seed variation, so the intervals are, if anything, a bit too narrow. In full honesty: we started at 10,000 draws and raised it to 100,000 after the runs that decide Claim 2, because the deciding bound moved with the bootstrap's own seed; at 100,000 and at a million it sits at +0.003.

12. **"Three seeds, is that enough?"** (Tim) It's three times the paper's one, and enough to see that every effect we call a win shows up on every seed (appendix A). It isn't enough to pin down seed variance; the bootstrap can only reshuffle the three we have.

13. **"Why do the benchmarks improve while preference accuracy drops?"** (Tim) That's our main open question. None of the three benchmarks measures the preferences ADPO trains on. One guess: the pseudo-labels let a LoRA run move further from its start in one epoch; the likelihood of the chosen answers drops 14 nats at γ = 1.5 against 0.6 for DPO. But the lead doesn't grow with distance, so that isn't the whole story. Label noise as an experiment would tell whether ADPO's lead depends on what the labels say at all.

14. **"Is your DPO baseline just too weak?"** (Simon) Possibly; it's the obvious objection. DPO with LoRA at the paper's learning rate moves the model little, while full DPO reaches 58.74, about ADPO's 58.80. But DPO gets nearly all its preference accuracy by step 300 of 940, so training longer at the same rate is unlikely to close the gap. A DPO run at a five times higher learning rate is the experiment we'd run next.

15. **"The labels are from GPT-4, not humans."** (Björn) True, in the paper and here. UltraFeedback's preferences are GPT-4 ratings, so a "query" reads a stored label. That's fine for counting how many labels a method needs; it does mean we haven't tested real human disagreement.

16. **"Why 1.5B and not 7B like the paper?"** (Björn) 7B doesn't fit our single 24 GB card for training. We chose the same recipe at a fifth of the size: Qwen2.5-1.5B after the same supervised fine-tuning on UltraChat as the paper's Zephyr-β, agreed with our TA.

17. **"What about γ = 0.5?"** (Simon) With 22 % of the labels, the lead over DPO shrinks to 0.25 points, and it falls 4.6 points behind γ = 1.5 on TruthfulQA. One seed only, so an indication: there is a floor below which the guesses stop helping.

18. **"Did you find anything wrong in the original work?"** (Björn) Two practical things. The README's `--Gamma=1.3` is silently ignored by the argument parser, so the run trains at the default γ = 2.0, a value the paper never reports. And the code can't count its queries, so the paper's headline number can't be reproduced from it. Paper, README and recipes also disagree on β and the schedule; we followed the paper's appendix C.

19. **"So should people use ADPO?"** (Björn) If labels are the bottleneck, it can save a lot of them at a lower threshold than the paper suggests. But know that it saves them by trusting its own guesses, which makes the model more confident and less in line with held-out preferences. Check that before you rely on it.

20. **"What would you do with more compute?"** (Björn) Three things, each about a day: label noise, to see whether ADPO's lead depends on the labels at all; DPO at a higher learning rate, against the weak-baseline objection; and γ = 0.5 on two more seeds.

## 4. Cheat sheet

The names in brackets say who presents each part, not who did it.

**The study.** Reproduction of Ji, He & Gu, *RLHF with Active Queries* (TMLR 2025), ML Reproducibility Challenge format. Qwen2.5-1.5B (after SFT on UltraChat), LoRA rank 64 on all linear layers, UltraFeedback 60,112 pairs, β 0.1, lr 1e-5, one epoch. ARC-Challenge (25-shot), HellaSwag (10-shot), TruthfulQA MC2 (0-shot). 8 arms, 3 seeds (γ 0.5: 1), 22 runs, about 180 GPU-hours on one RTX 3090.

**ADPO in one line.** Margin m = how much more the model now prefers answer 1 over answer 2; if |m| ≤ γ ask for the label and train like DPO, else train on the guess sign(m).

**Decision rule.** A beats B if the 95 % paired bootstrap interval (100,000 draws over seeds and questions, raised from 10,000 after the deciding runs) lies entirely above zero. Primary test at the paper's γ = 1.5; γ 1.0 and 0.5 are an exploratory sensitivity analysis.

**Claims.** Claim 1 (labels) is decided by γ, so the threshold sweep belongs to it. Claim 2 (pseudo-labels vs. query rule) is decided by the ablation without pseudo-labels.

| | Labels | Lead over DPO (average) | Verdict |
|---|---|---|---|
| Paper, LoRA, γ 1.5 | 52 % | +1.73 | |
| Ours, γ 1.5 (primary test) | 61 % | +1.54 [+1.02, +2.06] | Claim 1 **not** supported (labels) |
| Ours, γ 1.0 (exploratory) | 36 % | +1.63 [+0.85, +2.39] | Claim 1 **holds**, exploratory |
| Ours, γ 0.5 (1 seed) | 22 % | +0.25 [−0.80, +1.30] | indication only |
| Random 61 % | 61 % | −0.18 [−0.40, +0.01] | not distinguishable from DPO |
| Random 36 % | 36 % | −0.29 [−0.52, −0.08] | falls behind DPO |
| ADPO − matched random | | γ 1.5: +1.72, γ 1.0: +1.92 | ADPO wins clearly |
| No pseudo-labels − matched random | 87 % | +0.13 average, +0.13 [+0.003, +0.26] on HellaSwag | Claim 2 **narrowly fails**, largely supported |
| ADPO γ 1.5 − no pseudo-labels | | +1.57 | the pseudo-labels' share |

Held-out preference accuracy: DPO .700, γ 1.5 .679, γ 1.0 .640, γ 0.5 .593. Mean margin: 0.52, 1.40, 2.46, 4.36.

**Introduction (Timon).** Preference labels are the cost of RLHF. ADPO asks only where the model is unsure and claims DPO's quality with half the labels. The paper never runs the random-subset control that would show where the saving comes from.

**Method (Björn).** ADPO is a subclass of TRL's DPOTrainer whose loss matches the authors' code bit for bit. Same model, data and settings for every arm; only γ, pseudo-labels on or off, and the subset size change. Random subsets are the first n pairs of a seeded shuffle, matched per seed to the labels ADPO queried.

**Results (Simon).** ADPO beats DPO on all three benchmarks and every seed, at both 1.5 and 1.0. Claim 1 fails at the paper's 1.5 (61 % of labels), our primary test, and holds exploratively at 1.0 (36 %), where a random 36 % falls behind DPO. Absolute scores differ from the paper's because the model is a fifth of the size; the lead over DPO matches theirs.

**Controls and discussion (Tim).** Without pseudo-labels ADPO scores like DPO, and its query rule beats random by only 0.13 points on one benchmark. The pseudo-labels widen margins even on unseen pairs, so the model asks less because it is bolder, and its held-out preference accuracy falls from 70 % to 59 %. Limits: one small model, three seeds, a Claim 2 verdict decided by a bound of +0.003, an exploratory γ 1.0 with its control added after the fact, and random subsets that train fewer steps.

**Conclusion (Timon).** At the paper's threshold the claim fails; the saving is real one step lower, in an exploratory analysis, and it comes from the guessed labels, not from choosing the questions. Why benchmarks rise while preference accuracy falls is the open question. Next: label noise, a stronger DPO baseline, γ 0.5 on three seeds.
