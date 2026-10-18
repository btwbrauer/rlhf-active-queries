# One set of commands for every machine in the group. The recipes are plain uv
# commands, so they run the same in sh and in Windows PowerShell, and anyone
# without just can run them by hand. `just --list` shows the comment line right
# above each recipe, so that line says what the recipe does.

set windows-shell := ["powershell.exe", "-NoLogo", "-NoProfile", "-Command"]

# List the recipes.
default:
    @just --list

# Create .venv from uv.lock, with the Python from .python-version.
setup:
    uv sync --locked

# Check style and formatting with ruff.
lint:
    uv run ruff check
    uv run ruff format --check

# Fix what ruff can fix, and format.
fmt:
    uv run ruff check --fix
    uv run ruff format

# Type-check with basedpyright, in strict mode.
types:
    uv run basedpyright

# Run the tests.
test:
    uv run pytest

# Lint, type-check and test, before every push.
check: lint types test

# Settings after the config override it: `just train configs/smoke-adpo.yaml --gamma 1.5`.
# Train one run, as a YAML file in configs/ describes it.
train config *args:
    uv run python scripts/train.py --config {{ config }} {{ args }}

# `just evaluate runs/smoke-adpo --limit 20` is a smoke test on 20 questions per benchmark.
# Benchmark a model that train.py wrote, or one on the Hugging Face Hub.
evaluate model *args:
    uv run python scripts/evaluate.py --model {{ model }} {{ args }}

# Load every file in results/ into the local MLflow, as the experiment rl-hs26-p28-results.
mlflow-import:
    uv run python scripts/import_results.py

# Not on MLflow's default port 5000, which macOS's AirPlay receiver holds.
# Browse the group's runs and your own at http://127.0.0.1:5001, after importing results/.
mlflow: mlflow-import
    uv run mlflow ui --backend-store-uri sqlite:///mlflow.db --port 5001

# `just video SlotMachines` previews one scene. Manim is not a uv dependency, see video/README.md.
# Preview the intro video at 480p.
video *scenes="Intro":
    manim -ql video/scenes.py {{ scenes }}

# Render the intro video at 1080p, to media/videos/scenes/1080p60/Intro.mp4.
video-final:
    manim -qh video/scenes.py Intro
