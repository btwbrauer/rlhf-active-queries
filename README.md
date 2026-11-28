# rlhf-active-queries

Group project for Reinforcement Learning (Prof. Giorgia Ramponi, UZH), autumn semester 2026: a reproducibility study in the format of the ML Reproducibility Challenge, presented at the poster session on 15 December 2026.

**Paper:** Ji, He & Gu, *Reinforcement Learning from Human Feedback with Active Queries*, TMLR 2024 ([arXiv:2402.09401](https://arxiv.org/abs/2402.09401)), project P28 in the course. Its algorithm ADPO trains like DPO, but asks for a preference label only where the policy is unsure which answer is better, and otherwise trains on its own prediction. The paper reports DPO's quality with a fraction of the labels.

**Status:** ADPO is implemented on TRL and tested against the authors' code. All 22 runs of the study are done on one RTX 3090, three seeds per arm and ADPO at γ 0.5 on one, with their records in `results/`. The report is `report/main.tex`, the poster `poster/poster.typ`. [docs/open-questions.md](docs/open-questions.md) lists what is still open.

**Authors:** Björn Brauer, Simon Klipp, Tim Schmid, Timon Leupp.

## Setup

You need git, [uv](https://docs.astral.sh/uv/) and [just](https://just.systems/). uv fetches Python 3.13 and every package at the version `uv.lock` pins, so every machine runs the same environment. The [GitHub CLI](https://cli.github.com/) `gh` is the easiest way to clone the repository and push to it; `git clone https://github.com/btwbrauer/rlhf-active-queries` does the cloning as well.

On Windows, in PowerShell, with [Scoop](https://scoop.sh/):

```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
Invoke-RestMethod -Uri https://get.scoop.sh | Invoke-Expression
scoop install git uv just gh
```

On macOS, with [Homebrew](https://brew.sh/):

```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
brew install uv just gh
```

On Linux, uv's installer, just from PyPI through uv, and `gh` from the distribution's packages:

```sh
curl -LsSf https://astral.sh/uv/install.sh | sh
uv tool install rust-just
```

On NixOS, `direnv allow` or `nix develop` in the repository provides all of it. Then, on every system:

```sh
gh auth login                             # once, also lets git push over HTTPS
gh repo clone btwbrauer/rlhf-active-queries
cd rlhf-active-queries
just setup   # .venv from uv.lock, with Python 3.13 fetched by uv
just check   # ruff, basedpyright and pytest, before every push
```

`just` alone lists every recipe. They run the same in sh and in Windows PowerShell, and they are plain uv commands, so they also work by hand without just.

`just check` needs no GPU. Training does: on Linux and Windows, torch is the build for CUDA 13.0, which needs an NVIDIA driver from 580 on, and macOS runs on the CPU and Apple's GPU. The smoke configs fully fine-tune a 0.5B model and take about 22 GB of GPU memory, an RTX 3090 or 4090. Every run of the study trains on one RTX 3090.

## Training

One YAML file describes one run. The study has three, one per arm of its claims, all on `AIR-hl/Qwen2.5-1.5B-ultrachat200k` with LoRA as in the paper's appendix C; each takes about 10 hours on an RTX 3090, benchmarks included. The two smoke configs check the pipeline in a few minutes:

```sh
just train configs/dpo.yaml
just train configs/adpo.yaml
just train configs/adpo-no-pseudo-labels.yaml
just train configs/smoke-adpo.yaml
```

Any setting can be overridden on the command line, for example `just train configs/adpo.yaml --seed 2 --output_dir runs/adpo-s2`, and `--train_size` draws a random subset of that many pairs with the run's seed. Without `gamma` the run is DPO. Output goes to `runs/<name>/`, which git ignores, and the run's log to `runs/<name>/trainer_state.json`. The run's record for the group goes to `results/`, which git shares: one small JSON file per run with its settings, commit, hardware, curves and, once evaluated, its benchmark scores. [results/README.md](results/README.md) says more.

Every run also logs to MLflow as it trains, as a run named after its output directory in the experiment `rl-hs26-p28`. Without a server MLflow writes to `mlflow.db` in the repository, which git ignores. `just mlflow` loads every file in `results/` into the experiment `rl-hs26-p28-results` and then shows both at <http://127.0.0.1:5001>, so that after a `git pull` everyone sees everyone's runs. To log to a shared server instead, set `MLFLOW_TRACKING_URI` to its address.

## Evaluation

`scripts/evaluate.py` runs the paper's objective benchmarks through [lm-evaluation-harness](https://github.com/EleutherAI/lm-evaluation-harness), with the paper's settings: ARC-Challenge with 25 solved examples in the prompt, HellaSwag with 10 and TruthfulQA with none, scored by `acc_norm`, `acc_norm` and `mc2`.

```sh
just evaluate runs/smoke-adpo
just evaluate alignment-handbook/zephyr-7b-sft-full
```

The model is a directory that `train.py` wrote, or a checkpoint on the Hugging Face Hub. A directory with a LoRA adapter is scored on top of its base model, loaded by `adpo.evaluation` rather than through lm-eval's `peft` setting, which would first cut Qwen's embeddings to the size of its tokenizer. lm-eval's results go to `runs/<name>/eval/`. The scores with their standard errors, and every question's score for paired tests between models, join the run's results file and its run in MLflow, so that a model's benchmarks sit next to the labels it queried; a checkpoint from the Hub gets a file and a run of its own. `--limit 20` scores only the first 20 questions of each benchmark, as a smoke test, and records nothing. AlpacaEval and MT-Bench, which need GPT-4 as the judge, are not part of it.

## Reproducing the study

Every number in the report comes from the run records in `results/`, so checking it needs no GPU:

```sh
just setup     # the environment from uv.lock
just numbers   # every number the report quotes, from results/ (about 7 minutes on a CPU)
just figures   # the figures of report and poster, into figures/
```

Rerunning a run needs an NVIDIA card with 24 GB, about nine hours with its benchmarks. Each of the 22 runs is one of the three configs with the settings its record lists under `settings`; for example:

| Arm | Command for seed 2 |
|---|---|
| DPO | `just train configs/dpo.yaml --seed 2 --output_dir runs/dpo-s2` |
| ADPO, γ 1.5 | `just train configs/adpo.yaml --seed 2 --output_dir runs/adpo-s2` |
| ADPO, γ 1.0 or 0.5 | `just train configs/adpo.yaml --gamma 1.0 --seed 2 --output_dir runs/adpo-gamma-1.0-s2` |
| ADPO without pseudo-labels | `just train configs/adpo-no-pseudo-labels.yaml --seed 2 --output_dir runs/adpo-no-pseudo-labels-s2` |
| DPO on a random subset | `just train configs/dpo.yaml --train_size 37444 --seed 2 --output_dir runs/dpo-random-37444-s2` |

The subset sizes per seed are in the names of the records, `dpo-random-<size>-s<seed>`. Then `just evaluate runs/<name>` adds the benchmark scores to the run's new record in `results/`, and `just numbers` compares it with the rest. The commit a record names pins every library through `uv.lock`.

## Poster and report

The poster is written in [Typst](https://typst.app/docs/), which uv installs with everything else; the report in LaTeX, on the course's TMLR template, and needs a TeX distribution with pdfLaTeX and latexmk ([TeX Live](https://tug.org/texlive/), MacTeX or MiKTeX; on NixOS the dev shell brings it):

```sh
just poster   # figures from results/, then poster/poster.pdf, A0 portrait
just report   # figures from results/, then report/main.pdf
```

`scripts/figures.py` draws the figures from `results/` alone, so every figure can be redrawn and traced back to its runs; `just figures smoke-dpo smoke-adpo` draws only the runs named. The figures show arms, the runs of one configuration over their seeds, and one of them each arm's scores above DPO against the labels it queried, with the paired bootstrap of `src/adpo/analysis.py`. The poster uses only Typst's built-in fonts and those in `poster/fonts/`, so its PDF comes out the same everywhere. Red text in the report marks what a group member still has to fill in.

## Layout

| Path | What it holds |
|---|---|
| `src/adpo/` | `loss.py`, the ADPO loss; `trainer.py`, `ADPOTrainer` on TRL; `data.py`, the preference pairs; `evaluation.py`, the paper's benchmarks; `results.py`, the results files; `tracking.py`, the MLflow runs; `analysis.py`, the arms and the paired bootstrap between them; `figures.py`, the figures |
| `scripts/` | entry points: `train.py`, `evaluate.py`, `import_results.py` for `just mlflow`, `figures.py` for the figures, `report_numbers.py` for `just numbers`, `typeset.py` for the poster |
| `configs/` | one YAML file per run |
| `results/` | one JSON file per run, the record git shares; [results/README.md](results/README.md) |
| `tests/` | the loss against the authors' code, the trainer against TRL's DPO, the benchmark scores, the results files and the MLflow runs they become |
| `docs/` | [original-code.md](docs/original-code.md), what the authors' code does and where it disagrees with the paper; [design.md](docs/design.md), how ADPO sits on TRL; [open-questions.md](docs/open-questions.md) |
| `notes/theory/` | the dueling-bandit analysis behind ADPO |
| `poster/` | the poster in Typst, `poster.typ`; [poster/README.md](poster/README.md) |
| `report/` | the report in LaTeX, `main.tex`, its references, `refs.bib`, and the course's TMLR style files |
| `video/` | an intro video to the paper in Manim, scene code only; [video/README.md](video/README.md) says how to render it |

## License

The code is under the [Apache License 2.0](LICENSE). `tests/test_loss.py` transcribes a few lines of the authors' code, [jkx19/ActiveQuery](https://github.com/jkx19/ActiveQuery), under the same license and with their notice. The TMLR style files in `report/` are under the Apache License 2.0 too, in `report/LICENSE-tmlr`, and Source Sans 3 in `poster/fonts/` under the SIL Open Font License beside it. The University of Zurich's logo in `poster/uzh-logo.svg` is the university's and not covered by the license.
