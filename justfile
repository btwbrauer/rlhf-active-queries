# One set of commands for every machine in the group. The recipes are plain uv
# commands, so they run the same in sh and in Windows PowerShell, and anyone
# without just can run them by hand.

set windows-shell := ["powershell.exe", "-NoLogo", "-NoProfile", "-Command"]

default:
    @just --list

# Create .venv from uv.lock, with the Python from .python-version.
setup:
    uv sync --locked

lint:
    uv run ruff check
    uv run ruff format --check

fmt:
    uv run ruff check --fix
    uv run ruff format

types:
    uv run basedpyright

test:
    uv run pytest

# Lint, type-check and test, before every push.
check: lint types test
