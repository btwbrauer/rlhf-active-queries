# rlhf-active-queries

Group project P28 for Reinforcement Learning (Prof. Giorgia Ramponi, UZH), autumn semester 2026: a reproducibility study of Ji, He & Gu, *Reinforcement Learning from Human Feedback with Active Queries* (TMLR 2024), in the format of the ML Reproducibility Challenge. ADPO trains like DPO but queries a preference label only where the policy is unsure. All runs are done; what remains is the report, the poster and the poster session. `README.md` explains setup and reproduction in full, `docs/open-questions.md` lists what is still open.

## Team

Four authors, each leading one part. Ask the owner before reworking their part; small fixes anywhere are welcome as a pull request.

| Member | GitHub | Leads |
|---|---|---|
| Björn Brauer | `btwbrauer` | ADPO on TRL, the training pipeline and the runs; repository owner |
| Simon Klipp | | evaluation on the benchmarks, analysis of the results; methodology and results sections |
| Tim Schmid | `whyKirbyy` | the controls (random-subset baseline, seeds, held-out preference accuracy); discussion and limitations |
| Timon Leupp | | organization of the group's work; introduction, conclusion and the poster |

Dates: poster to the printer by Monday 14 December 2026, poster session 15 December, report due Friday 18 December.

## Stack

- Python 3.13 through [uv](https://docs.astral.sh/uv/), every version pinned in `uv.lock`. Never `pip install`; add a dependency with `uv add` and commit `pyproject.toml` with `uv.lock`.
- [just](https://just.systems/) is the command runner; every recipe is a plain uv command that also runs by hand, in sh and in PowerShell. `just` lists them.
- `flake.nix` with `.envrc` (`use flake`) puts uv, just, Manim and LaTeX on the PATH on NixOS; other systems install them as `README.md` says.
- Code lives in `src/adpo/`, entry points in `scripts/`, run configs in `configs/`, tests in `tests/`.

## Commands

```sh
just setup     # .venv from uv.lock
just check     # ruff (lint and format), basedpyright strict, pytest; run before every push
just fmt       # let ruff fix and format
just numbers   # every number the report and poster quote, from results/ alone (about 7 min, CPU)
just figures   # the figures for report and poster, into figures/
just report    # report/main.pdf with latexmk
just poster    # poster/poster.pdf with Typst
just train configs/<arm>.yaml [--seed N ...]   # needs a 24 GB NVIDIA GPU
just evaluate runs/<name>
```

`just check` needs no GPU. basedpyright runs in strict mode; fix the types rather than adding ignores, and keep the reason next to any ignore that is unavoidable. ruff's rules and the allowed Unicode math symbols (γ, σ, −) are in `pyproject.toml`.

## Report, poster and video

- **Report:** LaTeX in the course's TMLR template, `report/main.tex`, 8 to 12 pages up to the conclusion. Every number in the text must come out of `just numbers`, which reads only `results/`; when a number changes, change the script first. Authors' e-mails and student IDs live only in `report/authors.tex`, which git ignores; never put them anywhere else in the repository.
- **Poster:** Typst, A0 portrait. Wording goes in `poster/content.typ`, palette and grid in `poster/layout.typ`, page and type in `poster/poster.typ`. It must stay on one page and be readable by someone outside the field. Its figures come from `scripts/figures.py` and `src/adpo/poster_figures.py`; `poster/README.md` has the sizes and fonts.
- **Video:** Manim scenes in `video/scenes.py`, one scene per storyboard row in `video/README.md`; English, no sound, captions on screen. Renders go to `media/`, which git ignores.
- Figures are always drawn from `results/` by script, never edited by hand.
- Plain language: the audience is people who do not know the topic.

## Git

- One logical change per commit. The subject is a plain imperative sentence of at most 70 characters, without a type prefix, as in `git log`; the body says why.
- Changes to the report or poster go through a pull request, so the part's owner can review; proofreading as one commit per suggestion, so each can be dropped.
- Push, merge, open or close pull requests, tag, publish a release or change the repository's visibility only when the person you work for says so explicitly. Never force-push a shared branch.
- No `Co-Authored-By` or "Generated with" lines for AI tools; the report's AI Use Disclosure covers that.

## Never commit

- `runs/`, model weights and checkpoints; `mlflow.db`, `mlruns/`, `mlartifacts/` (MLflow's database cannot be merged).
- Built output: `figures/`, `media/`, the PDFs and LaTeX build files.
- `report/authors.tex` and any other personal data of the authors.
- Secrets: Hugging Face or OpenAI tokens, `.env`, credentials of any kind.
- Smoke-test records in `results/`; commit only the records of runs the group should see.
- Personal machine paths, editor settings and `.claude/settings.local.json`.
