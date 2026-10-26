# Open questions

What is not decided yet, in the order that makes each next answer cheaper. A question leaves this list once it is settled, and the decision goes where it takes effect.

Settled so far: the paper is P28, Ji, He & Gu, *Reinforcement Learning from Human Feedback with Active Queries* (TMLR 2024), assigned on 29 September 2026 with Cyrille Kone as TA. The framework is PyTorch with TRL, ADPO being a subclass of TRL's `DPOTrainer`, see [design.md](design.md). In the meeting on 20 October 2026 the TA agreed to the scope our mail of the day before proposed: `AIR-hl/Qwen2.5-1.5B-ultrachat200k`, the recipe of the paper's Zephyr-β at a fifth of its size, trained with LoRA on UltraFeedback and evaluated on ARC, HellaSwag and TruthfulQA, without the benchmarks judged by GPT-4. Every run trains on one RTX 3090, see [design.md](design.md#hardware); the GPUs the university could offer would not add much.

## 1. Which claims

The TA asked for one or two claims, worked out thoroughly, rather than the three of our mail. Worked out means stated so that they can fail: a number, a metric, the comparison that tests it, and a spread over seeds that decides it. Candidates:

- ADPO reaches the quality of DPO with at most half of the preference labels. In the paper's LoRA setting, which ours scales down, ADPO queries 32k of the 61k pairs, 52 %, and averages 63.33 against DPO's 61.60, seven tenths of that lead coming from TruthfulQA (appendix C, table 3). How many labels ADPO saves depends on γ, which the paper sets anew for every setting, see [original-code.md](original-code.md#the-headline-number).
- ADPO saves its labels through the pseudo-labels, not by choosing which pairs to query. The paper reads its results the other way, as ADPO selecting "the most informative data" (section 7.2), while its own ablations point here: without pseudo-labels ADPO scores like DPO (appendix D.1), and of four thresholds the smallest, with the fewest labels, scores best (D.2). What the paper leaves out is the baseline every claim of active learning needs, DPO on a random subset of the same size. The test is that baseline, ADPO without pseudo-labels at the same γ, where the paper compares across different ones, and a sweep over γ that goes below the paper's smallest value of 1.0.

The bounds of Theorem 5.1, a third candidate before, would be checked by proof rather than by experiment, and stay in `notes/theory/`.

## 2. Whether the benchmarks can tell the arms apart

With LoRA, the paper's ADPO and DPO differ by a point or less on ARC and HellaSwag, at the edge of what one run per arm resolves, and by three to seven points on TruthfulQA. Whether preference training moves these benchmarks at all at 1.5B parameters with LoRA is open, and the model cards report no scores. Evaluating the starting model and `AIR-hl/Qwen2.5-1.5B-DPO`, the same start after full DPO on UltraFeedback, answers it before our first run. If the gap is small, the claims have to rest on held-out preference accuracy, which every run already logs, or on a reward model judging generated answers.

## 3. How the group works in this repository

Exactly four students. Björn implements the study and runs it; Simon, Tim and Timon review it, look for bugs and approve each change. Open: whether changes reach `main` only as pull requests one of them has approved, or as direct pushes reviewed afterwards. basedpyright runs in strict mode except for the types the ML libraries leave unknown; if even that costs the group more than it catches, `standard` is a one-line change in `pyproject.toml`.

## 4. Seeds, logging and results

How many seeds per configuration, where raw results live, and how every figure on the poster traces back to the run that produced it. Each run logs to `runs/<name>/trainer_state.json` and to MLflow, both outside git, and writes its record to `results/`, which git shares and `just mlflow` loads into everyone's MLflow; the poster's figures should be drawn from those files. Open: how many seeds, and whether the group also wants a shared MLflow server, to follow runs while they train.

## 5. The poster

Poster session on 15 December 2026. Poster and report are written in Typst, `just poster` and `just report` build them, and their figures are drawn from `results/`. Open: whether the course asks for a written report next to the poster, and in which format, which our mail of 19 October asked the TA.

## 6. After the course

The repository stays private while the course runs. Open: whether it goes public afterwards, and under which license. `tests/test_loss.py` transcribes a few lines of the authors' Apache-2.0 code with their notice, which a public release has to keep.
