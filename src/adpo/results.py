"""One small JSON file per run in results/, the record of the run that git shares.

MLflow's database is binary and changes with every run, so git cannot merge it
and every machine keeps its own. What the group and the poster need from a run
goes into a text file instead: the settings that differ from the defaults, the
commit and hardware the run used, the curves it logged and its benchmark scores,
overall and per question.
The file is named after the run and the second it started, so that two people's
runs never touch the same file. import_results() loads every file into the
local MLflow, so that each machine shows the whole group's runs.
"""

import json
import re
import subprocess
from collections.abc import Iterable, Mapping
from dataclasses import MISSING, fields
from datetime import UTC, datetime
from hashlib import sha256
from pathlib import Path
from typing import Any

import torch
from mlflow.entities import Metric, Param, RunTag
from mlflow.tracking import MlflowClient

from adpo.tracking import EXPERIMENT

RESULTS = Path("results")
# The experiment import_results() fills, next to the one runs log to live.
IMPORTED = f"{EXPERIMENT}-results"
# The file in a run's output directory that names its results file.
POINTER = "results.txt"
# Settings that describe the machine, the moment or a secret, not the run.
UNRECORDED = frozenset({"logging_dir", "hub_token"})
# A list of numbers as json.dumps indents it, one per line. Only a list breaks
# lines in JSON, never a string, so no text inside a string can match.
NUMBERS = re.compile(r"\[\n\s*(-?[\d.eE+-]+(?:,\n\s*-?[\d.eE+-]+)*)\n\s*\]")


def changed(values: Mapping[str, Any], cls: type[Any]) -> dict[str, Any]:
    """The settings that differ from the field defaults of cls.

    The defaults themselves follow from the commit, which pins every library.
    They are read off the fields, not from an instance, whose __post_init__
    might check the hardware.
    """
    defaults: dict[str, Any] = {}
    for f in fields(cls):
        if f.default is not MISSING:
            defaults[f.name] = f.default
        elif f.default_factory is not MISSING:
            defaults[f.name] = f.default_factory()
    return {
        key: value
        for key, value in values.items()
        if key not in UNRECORDED and (key not in defaults or value != defaults[key])
    }


def now() -> datetime:
    return datetime.now(UTC)


def record_training(
    output_dir: Path,
    *,
    name: str,
    settings: Mapping[str, Any],
    history: Iterable[Mapping[str, Any]],
    started: datetime,
    source: Mapping[str, Any],
    directory: Path = RESULTS,
) -> Path:
    """Write a training run's results file, and point its output directory at it.

    ``source`` is the run's :func:`provenance`, taken as it started. By its end,
    hours later, the checkout may hold work that the run never ran.
    """
    path = directory / f"{name}-{started:%Y%m%d-%H%M%S}.json"
    write(
        path,
        {
            "run": name,
            "started": started.isoformat(timespec="seconds"),
            "finished": now().isoformat(timespec="seconds"),
            **source,
            "settings": dict(settings),
            "history": list(history),
        },
    )
    (output_dir / POINTER).write_text(path.as_posix())
    return path


def record_benchmarks(
    model: str,
    scores: Mapping[str, float],
    evaluation: Mapping[str, str],
    *,
    per_question: Mapping[str, list[float]] | None = None,
    directory: Path = RESULTS,
) -> Path:
    """Add benchmark scores to the results file of the run that trained model.

    ``per_question`` holds each benchmark's score on every question, for
    paired tests between models. A model that no run on this machine trained,
    a checkpoint from the Hugging Face Hub for instance, gets a results file
    of its own.
    """
    pointer = Path(model) / POINTER
    path = Path(pointer.read_text().strip()) if pointer.is_file() else None
    if path is not None and path.is_file():
        record = json.loads(path.read_text())
    else:
        name = Path(model).name
        path = directory / f"{name}-{now():%Y%m%d-%H%M%S}.json"
        record = {"run": name, "model": model, **provenance()}
    record["benchmarks"] = dict(scores)
    if per_question is not None:
        record["per_question"] = dict(per_question)
    record["evaluation"] = dict(evaluation)
    write(path, record)
    return path


def import_results(directory: Path = RESULTS) -> dict[str, int]:
    """Mirror every results file into the experiment IMPORTED of the local MLflow.

    A file that is there unchanged is skipped, a changed one replaces its run,
    and a run whose file is gone is deleted, so that running this after every
    git pull keeps the experiment equal to results/.
    """
    client = MlflowClient()
    found = client.get_experiment_by_name(IMPORTED)
    experiment_id = found.experiment_id if found else client.create_experiment(IMPORTED)
    runs = {
        run.data.tags.get("results.file", ""): run
        for run in client.search_runs([experiment_id], max_results=10_000)
    }
    files = {path.name: path for path in sorted(directory.glob("*.json"))}
    counts = {"imported": 0, "unchanged": 0, "removed": 0}
    for file, run in runs.items():
        if file not in files:
            client.delete_run(run.info.run_id)
            counts["removed"] += 1
    for file, path in files.items():
        text = path.read_text()
        digest = sha256(text.encode()).hexdigest()
        run = runs.get(file)
        if run is not None and run.data.tags.get("results.digest") == digest:
            counts["unchanged"] += 1
            continue
        if run is not None:
            client.delete_run(run.info.run_id)
        log_record(client, experiment_id, file, digest, json.loads(text))
        counts["imported"] += 1
    return counts


def log_record(
    client: MlflowClient, experiment_id: str, file: str, digest: str, record: Mapping[str, Any]
) -> None:
    started = millis(record.get("started")) or int(now().timestamp() * 1000)
    run_id = client.create_run(
        experiment_id, start_time=started, run_name=record.get("run", file)
    ).info.run_id
    history: list[Mapping[str, Any]] = record.get("history", [])
    last_step = max((int(entry.get("step", 0)) for entry in history), default=0)
    metrics = [
        Metric(key, float(value), started, int(entry.get("step", 0)))
        for entry in history
        for key, value in entry.items()
        if key != "step" and isinstance(value, int | float) and not isinstance(value, bool)
    ]
    metrics += [
        Metric(key, float(value), started, last_step)
        for key, value in record.get("benchmarks", {}).items()
    ]
    params = [Param(key, str(value)[:6000]) for key, value in record.get("settings", {}).items()]
    tags = {
        "results.file": file,
        "results.digest": digest,
        **{key: record.get(key) for key in ("commit", "dirty", "device", "torch", "model")},
        **{f"eval.{key}": value for key, value in record.get("evaluation", {}).items()},
    }
    # MLflow takes at most 1000 metrics and 100 parameters or tags per batch.
    for i in range(0, len(metrics), 1000):
        client.log_batch(run_id, metrics=metrics[i : i + 1000])
    for i in range(0, len(params), 100):
        client.log_batch(run_id, params=params[i : i + 100])
    client.log_batch(
        run_id, tags=[RunTag(key, str(value)) for key, value in tags.items() if value is not None]
    )
    client.set_terminated(run_id, end_time=millis(record.get("finished")))


def millis(timestamp: str | None) -> int | None:
    return int(datetime.fromisoformat(timestamp).timestamp() * 1000) if timestamp else None


def provenance() -> dict[str, Any]:
    """The commit and hardware a run used; dirty means tracked files had changed."""
    if torch.cuda.is_available():
        device = torch.cuda.get_device_name(0)
    elif torch.backends.mps.is_available():
        device = "mps"
    else:
        device = "cpu"
    return {
        "commit": git("rev-parse", "HEAD"),
        "dirty": bool(git("status", "--porcelain", "--untracked-files=no")),
        "device": device,
        "torch": torch.__version__,
    }


def git(*args: str) -> str | None:
    try:
        return subprocess.run(
            ["git", *args], capture_output=True, text=True, check=True
        ).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return None


def write(path: Path, record: Mapping[str, Any]) -> None:
    """Write record as indented JSON, but each list of numbers on a single line.

    A run's scores per question come to ten thousand numbers for HellaSwag,
    which at one per line would bury the rest of the file and its diffs.
    """
    path.parent.mkdir(parents=True, exist_ok=True)
    text = NUMBERS.sub(
        lambda match: "[" + ", ".join(n.strip() for n in match[1].split(",")) + "]",
        json.dumps(record, indent=2, default=str),
    )
    path.write_text(text + "\n")
