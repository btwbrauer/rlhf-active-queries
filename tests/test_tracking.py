"""Benchmark scores join the run that trained the model, or a run of their own."""

from pathlib import Path

import pytest
from mlflow.tracking import MlflowClient

from adpo.tracking import log_scores


@pytest.fixture
def client(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> MlflowClient:
    monkeypatch.setenv("MLFLOW_TRACKING_URI", f"sqlite:///{tmp_path / 'mlflow.db'}")
    monkeypatch.setenv("MLFLOW_EXPERIMENT_NAME", "test")
    return MlflowClient()


def test_scores_join_the_newest_run_of_the_same_name(client: MlflowClient) -> None:
    # A rerun of a config overwrites its output directory, so the model on disk
    # is the newest run's.
    experiment_id = client.create_experiment("test")
    older = client.create_run(experiment_id, start_time=1, run_name="smoke-adpo")
    newer = client.create_run(experiment_id, start_time=2, run_name="smoke-adpo")
    run_id = log_scores("smoke-adpo", {"hellaswag/acc_norm": 0.5}, {"eval.dtype": "auto"})
    assert run_id == newer.info.run_id
    assert client.get_run(run_id).data.metrics == {"hellaswag/acc_norm": 0.5}
    assert client.get_run(older.info.run_id).data.metrics == {}


def test_a_model_that_no_run_trained_gets_a_run_of_its_own(client: MlflowClient) -> None:
    run_id = log_scores("zephyr-7b-sft-full", {"hellaswag/acc_norm": 0.5}, {})
    run = client.get_run(run_id)
    assert run.info.run_name == "zephyr-7b-sft-full"
    assert run.data.metrics == {"hellaswag/acc_norm": 0.5}
