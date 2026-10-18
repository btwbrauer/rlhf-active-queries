# Open questions

What is not decided yet, in the order that makes each next answer cheaper. A question leaves this list once it is settled, and the decision goes where it takes effect.

Settled so far: the paper is P28, Ji, He & Gu, *Reinforcement Learning from Human Feedback with Active Queries* (TMLR 2024), assigned on 29 September 2026 with Cyrille Kone as TA. The framework is PyTorch with TRL, ADPO being a subclass of TRL's `DPOTrainer`, see [design.md](design.md).

## 1. Which claims

The one to three claims we test get agreed with the TA by mid-October, and by the end of October we should know exactly what we run. Candidates:

- ADPO matches DPO with fewer preference labels. The paper states the saving inconsistently, from a quarter to three quarters of the labels, see [original-code.md](original-code.md#the-headline-number), so the claim needs a number, and the number needs a γ.
- The trade-off behind it: quality against label budget over a grid of γ, which the paper only sketches (appendix D.2: γ from 1.0 upwards).
- The theory: the regret and query bounds of Theorem 5.1 for APPO, checked step by step in `notes/theory/`.

## 2. Base model and evaluation

The paper starts from 7B checkpoints that were fine-tuned on instructions but never on preferences. Small instruction-tuned models such as Qwen2.5-0.5B-Instruct have had preference training already. The smoke test uses one anyway, the real runs need a start without it: a small checkpoint after supervised fine-tuning only, or our own on UltraChat, the way Zephyr was made.

The paper evaluates on ARC, HellaSwag and TruthfulQA through lm-evaluation-harness, which runs locally, and on AlpacaEval and MT-Bench, which use GPT-4 as the judge and cost API money. The first three run through `scripts/evaluate.py` with the paper's settings. Open: whether AlpacaEval and MT-Bench too, with which judge, and whether held-out preference accuracy, which every run already logs, is enough for the smoke tests.

## 3. How the group works in this repository

Exactly four students. Open: GitHub access for everyone, whether `main` takes direct pushes or only reviewed pull requests, and who owns which part. basedpyright runs in strict mode except for the types the ML libraries leave unknown; if even that costs the group more than it catches, `standard` is a one-line change in `pyproject.toml`.

## 4. Where the experiments run

torch is locked to the build for CUDA 13.0, which needs an NVIDIA driver from 580 on and runs on GPUs from Turing (RTX 20xx) to Blackwell (RTX 50xx). Development runs on one RTX 3090 with 24 GB. That fully fine-tunes a model of about 0.5B parameters in float32, where weights, gradients and Adam's two moments take 16 bytes per parameter; larger models need LoRA, and a 7B model QLoRA. The course provides compute on RenkuLab, with more on request. Open: which GPUs and which driver RenkuLab offers, and whether a run there needs another torch build.

## 5. Seeds, logging and results

How many seeds per configuration, where raw results live, and how every figure on the poster traces back to the run that produced it. Each run logs to `runs/<name>/trainer_state.json` and to MLflow, both outside git, and writes its record to `results/`, which git shares and `just mlflow` loads into everyone's MLflow; the poster's figures should be drawn from those files. Open: how many seeds, and whether the group also wants a shared MLflow server, to follow runs while they train.

## 6. The poster

Poster session on 15 December 2026. Poster and report are written in Typst, `just poster` and `just report` build them, and their figures are drawn from `results/`. Open: whether the course asks for a written report next to the poster, and in which format; the mail with the claims can ask the TA.

## 7. After the course

The repository stays private while the course runs. Open: whether it goes public afterwards, and under which license. `tests/test_loss.py` transcribes a few lines of the authors' Apache-2.0 code with their notice, which a public release has to keep.
