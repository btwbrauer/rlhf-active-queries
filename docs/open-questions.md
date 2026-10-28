# Open questions

What is not decided yet, in the order that makes each next answer cheaper. A question leaves this list once it is settled, and the decision goes where it takes effect.

Settled so far: the paper is P28, Ji, He & Gu, *Reinforcement Learning from Human Feedback with Active Queries* (TMLR 2024), assigned on 29 September 2026 with Cyrille Kone as TA. The framework is PyTorch with TRL, ADPO being a subclass of TRL's `DPOTrainer`, see [design.md](design.md). In the meeting on 20 October 2026 the TA agreed to the scope our mail of the day before proposed: `AIR-hl/Qwen2.5-1.5B-ultrachat200k`, the recipe of the paper's Zephyr-β at a fifth of its size, trained with LoRA on UltraFeedback and evaluated on ARC, HellaSwag and TruthfulQA, without the benchmarks judged by GPT-4. Every run trains on one RTX 3090, see [design.md](design.md#hardware); the GPUs the university could offer would not add much. The study tests two claims, stated in the scope of reproducibility in `report/report.typ`: that ADPO reaches DPO's quality with at most half of the labels, and that what saves the labels is the pseudo-labels, not the choice of queries.

## 1. Whether the benchmarks can tell the arms apart

With LoRA, the paper's ADPO and DPO differ by a point or less on ARC and HellaSwag, at the edge of what one run per arm resolves, and by three to seven points on TruthfulQA. At 1.5B parameters preference training does move them: `AIR-hl/Qwen2.5-1.5B-DPO`, the same start after full DPO on UltraFeedback, scores 2.9 points above the starting model on ARC, 1.5 on HellaSwag and 2.9 on TruthfulQA, see `results/`. Our first LoRA run moves them about as far, at β 0.1 where that model trained every weight at β 0.01: `adpo-s1` scores 2.6 points above the starting model on ARC, 1.3 on HellaSwag and 4.2 on TruthfulQA. On seed 1 ADPO leads DPO on all three, by 1.8, 0.6 and 2.9 points, beyond the 95 % interval of the paired difference over questions, ±1.2, ±0.2 and ±0.9, while DPO leads on held-out preference accuracy, 0.698 against 0.674. Without pseudo-labels, at the same γ, ADPO queried 52,199 labels, 87 %, and scores like DPO: within 0.3 points on each benchmark, inside the interval, ±0.6, ±0.2 and ±0.1, and with DPO's answer to 99 % of the ARC and HellaSwag questions. ADPO leads it by about as much as it leads DPO. DPO on a random subset as large as ADPO's queries, 36,270 pairs, scores like DPO as well: within 0.2 points on each benchmark, inside the interval, while ADPO leads it by 2.0, 0.7 and 3.0 points. Its record counts 35,840 of them, since its log ends seven steps early. On seed 1, then, the benchmarks tell the arms that train on pseudo-labels from those that do not, but not three fifths of the labels from all of them. Open: whether the lead holds over seeds, a spread the interval over questions leaves out. If the gap between the arms is small, the claims have to rest on held-out preference accuracy, which every run already logs, or on a reward model judging generated answers.

## 2. How the group works in this repository

Exactly four students. Björn implements the study and runs it; Simon, Tim and Timon review it, look for bugs and approve each change. Open: whether changes reach `main` only as pull requests one of them has approved, or as direct pushes reviewed afterwards. basedpyright runs in strict mode except for the types the ML libraries leave unknown; if even that costs the group more than it catches, `standard` is a one-line change in `pyproject.toml`.

## 3. Seeds, logging and results

How many seeds per configuration, where raw results live, and how every figure on the poster traces back to the run that produced it. Each run logs to `runs/<name>/trainer_state.json` and to MLflow, both outside git, and writes its record to `results/`, which git shares and `just mlflow` loads into everyone's MLflow; the poster's figures should be drawn from those files. The study's runs also log live to an MLflow server in Björn's own network, which only Björn reaches; the group follows them through `results/`. Open: how many seeds per arm, three as planned if the GPU time allows.

## 4. The poster

Poster session on 15 December 2026. Poster and report are written in Typst, `just poster` and `just report` build them, and their figures are drawn from `results/`. Open: whether the course asks for a written report next to the poster, and in which format, which our mail of 19 October asked the TA.

## 5. After the course

The repository stays private while the course runs. Open: whether it goes public afterwards, and under which license. `tests/test_loss.py` transcribes a few lines of the authors' Apache-2.0 code with their notice, which a public release has to keep.
