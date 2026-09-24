# rl-hs26-project

Group project for Reinforcement Learning (Prof. Giorgia Ramponi, UZH), autumn semester 2026: a reproducibility study of a published RL paper in the format of the ML Reproducibility Challenge, presented at the poster session on 15 December 2026.

**Status:** tooling only. The paper and a TA supervisor are assigned on 29 September 2026. [docs/open-questions.md](docs/open-questions.md) lists what is still open.

## Setup

Dependencies are locked in `uv.lock`, so every machine resolves the same versions. Install [uv](https://docs.astral.sh/uv/getting-started/installation/) and [just](https://just.systems/man/en/packages.html), then:

```sh
just setup   # .venv from uv.lock, with Python 3.13 fetched by uv if missing
just check   # ruff and basedpyright, before every push
```

On NixOS, `direnv allow` (or `nix develop`) provides uv and just. The recipes run the same in sh and in Windows PowerShell, and they are plain uv commands, so they also work by hand without just.
