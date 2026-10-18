"""Fixtures shared by the tests."""

from pathlib import Path

import pytest
from mlflow.tracking import MlflowClient


@pytest.fixture
def mlflow_client(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> MlflowClient:
    """An MLflow of its own for one test, in a temporary SQLite file."""
    monkeypatch.setenv("MLFLOW_TRACKING_URI", f"sqlite:///{tmp_path / 'mlflow.db'}")
    monkeypatch.setenv("MLFLOW_EXPERIMENT_NAME", "test")
    return MlflowClient()
