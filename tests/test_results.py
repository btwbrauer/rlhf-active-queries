"""Results files: what a run records in them, and how they mirror into MLflow."""

import json
from dataclasses import dataclass
from datetime import UTC, datetime
from pathlib import Path

from mlflow.tracking import MlflowClient

from adpo.results import IMPORTED, changed, import_results, record_benchmarks, record_training

STARTED = datetime(2026, 10, 18, 1, 2, 3, tzinfo=UTC)
SOURCE = {"commit": "0cd6a3e", "dirty": False, "device": "cpu", "torch": "2.14.1"}


@dataclass
class Settings:
    beta: float = 0.1
    gamma: float | None = None
    logging_dir: str | None = None


def train(tmp_path: Path, name: str, queries: list[int]) -> Path:
    output_dir = tmp_path / "runs" / name
    output_dir.mkdir(parents=True)
    return record_training(
        output_dir,
        name=name,
        settings={"gamma": 1.3},
        history=[{"step": 10 * (i + 1), "queries/total": q} for i, q in enumerate(queries)],
        started=STARTED,
        source=SOURCE,
        directory=tmp_path / "results",
    )


def test_a_run_records_the_commit_it_started_from(tmp_path: Path) -> None:
    # Not the checkout's commit at the end, which may hold later work.
    record = json.loads(train(tmp_path, "smoke-adpo", [40]).read_text())
    assert {key: record[key] for key in SOURCE} == SOURCE


def test_only_settings_off_their_defaults_are_recorded() -> None:
    # logging_dir holds the date and the host name, which no run should share.
    values = {"beta": 0.1, "gamma": 1.3, "logging_dir": "runs/x/Oct18_01-02-03_host"}
    assert changed(values, Settings) == {"gamma": 1.3}


def test_benchmarks_join_the_file_of_the_run_that_trained_the_model(tmp_path: Path) -> None:
    path = train(tmp_path, "smoke-adpo", [40])
    assert path.name == "smoke-adpo-20261018-010203.json"
    record_benchmarks(
        str(tmp_path / "runs" / "smoke-adpo"),
        {"hellaswag/acc_norm": 0.5},
        {"dtype": "auto"},
        directory=tmp_path / "results",
    )
    record = json.loads(path.read_text())
    assert record["settings"] == {"gamma": 1.3}
    assert record["history"] == [{"step": 10, "queries/total": 40}]
    assert record["benchmarks"] == {"hellaswag/acc_norm": 0.5}
    assert [p.name for p in (tmp_path / "results").iterdir()] == [path.name]


def test_a_checkpoint_from_the_hub_gets_a_file_of_its_own(tmp_path: Path) -> None:
    path = record_benchmarks(
        "alignment-handbook/zephyr-7b-sft-full", {"hellaswag/acc_norm": 0.5}, {}, directory=tmp_path
    )
    assert path.name.startswith("zephyr-7b-sft-full-")
    assert json.loads(path.read_text())["model"] == "alignment-handbook/zephyr-7b-sft-full"


def test_mlflow_follows_the_results_files(tmp_path: Path, mlflow_client: MlflowClient) -> None:
    results = tmp_path / "results"
    gone = train(tmp_path, "smoke-dpo", [40, 80])
    kept = train(tmp_path, "smoke-adpo", [40, 75])
    assert import_results(results) == {"imported": 2, "unchanged": 0, "removed": 0}
    assert import_results(results) == {"imported": 0, "unchanged": 2, "removed": 0}

    gone.unlink()
    record_benchmarks(
        str(tmp_path / "runs" / "smoke-adpo"), {"hellaswag/acc_norm": 0.5}, {}, directory=results
    )
    assert import_results(results) == {"imported": 1, "unchanged": 0, "removed": 1}

    experiment = mlflow_client.get_experiment_by_name(IMPORTED)
    assert experiment is not None
    (run,) = mlflow_client.search_runs([experiment.experiment_id])
    assert run.data.tags["results.file"] == kept.name
    assert run.data.params == {"gamma": "1.3"}
    assert run.data.metrics["hellaswag/acc_norm"] == 0.5
    history = mlflow_client.get_metric_history(run.info.run_id, "queries/total")
    assert [(m.step, m.value) for m in history] == [(10, 40.0), (20, 75.0)]


def test_scores_per_question_keep_one_line_per_benchmark(tmp_path: Path) -> None:
    per_question = {"arc_challenge/acc_norm": [1.0, 0.0, 1.0], "truthfulqa_mc2/acc": [0.25, 1e-05]}
    path = record_benchmarks(
        "org/model",
        {"arc_challenge/acc_norm": 2 / 3},
        {},
        per_question=per_question,
        directory=tmp_path,
    )
    text = path.read_text()
    assert '"arc_challenge/acc_norm": [1.0, 0.0, 1.0]' in text
    assert '"truthfulqa_mc2/acc": [0.25, 1e-05]' in text
    assert json.loads(text)["per_question"] == per_question
